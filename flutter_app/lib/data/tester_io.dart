import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'models.dart';
import 'node_generator.dart';

typedef SocketOpener = Future<Socket> Function(
  String ip,
  int port,
  String sniHost,
  bool useTls,
  Duration timeout,
);

/// Worker 健康检测（200 OK）与优选节点并发端到端测速（Android / Windows 原生 dart:io）。
class TesterService {
  TesterService({this.socketOpener});

  final SocketOpener? socketOpener;

  static const _browserUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

  /// 建立 TCP（及严格校验证书的 TLS）连接：
  /// 绝不跳过证书验证，防止恶意/被劫持候选节点在测速阶段窃取真实 UUID。
  Future<Socket> _openSocket(
    String ip,
    int port,
    String sniHost,
    bool useTls,
    Duration timeout,
  ) async {
    if (socketOpener != null) {
      return socketOpener!(ip, port, sniHost, useTls, timeout);
    }
    final raw = await Socket.connect(ip, port, timeout: timeout);
    if (!useTls) return raw;
    try {
      return await SecureSocket.secure(
        raw,
        host: sniHost,
      ).timeout(timeout);
    } catch (_) {
      raw.destroy();
      rethrow;
    }
  }

  /// 优先解析 IPv4 地址（避免手机 5G/双栈环境先拿到不通的 IPv6 地址导致 80/443 测速超时）。
  Future<String?> _resolvePreferredIp(String addr) async {
    final clean = addr.replaceAll('[', '').replaceAll(']', '');
    final direct = InternetAddress.tryParse(clean);
    if (direct != null) return direct.address;
    try {
      final v4 = await InternetAddress.lookup(
        clean,
        type: InternetAddressType.IPv4,
      ).timeout(const Duration(seconds: 4));
      if (v4.isNotEmpty) return v4.first.address;
    } catch (_) {}
    final any = await InternetAddress.lookup(clean)
        .timeout(const Duration(seconds: 4));
    return any.isNotEmpty ? any.first.address : null;
  }

  Future<HealthResult> checkWorkerHealth({
    required String host,
    required String preferText,
    required bool useTls,
  }) async {
    final defaultPort = useTls ? 443 : 80;
    final entries = parsePreferEntries(preferText, defaultPort: defaultPort);
    final candidates = <(String, int, String)>[
      for (final e in entries)
        (e.address, e.port, e.remark.isNotEmpty ? e.remark : '默认线路'),
    ];
    if (!candidates.any((c) => c.$1 == host && c.$2 == defaultPort)) {
      candidates.add((host, defaultPort, '直连默认'));
    }

    var lastErr = '';
    for (final (addr, port, label) in candidates.take(6)) {
      final sw = Stopwatch()..start();
      Socket? sock;
      try {
        final ip = await _resolvePreferredIp(addr);
        if (ip == null) continue;

        sock = await _openSocket(ip, port, host, useTls, const Duration(seconds: 5));
        sock.write(
          'GET / HTTP/1.1\r\n'
          'Host: $host\r\n'
          'User-Agent: $_browserUserAgent\r\n'
          'Connection: close\r\n\r\n',
        );
        await sock.flush();

        final bytes = await _readUntil(
          sock,
          timeout: const Duration(seconds: 5),
          stopWhen: (buf) =>
              buf.length >= 2048 ||
              utf8.decode(buf, allowMalformed: true).contains('\r\n\r\n'),
        );
        final ms = sw.elapsedMilliseconds;
        final text = utf8.decode(bytes, allowMalformed: true);
        final lines = text.split('\r\n');
        final statusLine = lines.isNotEmpty ? lines.first : '';
        final parts = statusLine.split(' ');
        final statusCode = parts.length >= 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
        final sepIdx = text.indexOf('\r\n\r\n');
        final body = sepIdx != -1 ? text.substring(sepIdx + 4).trim() : '';

        if (statusCode == 200) {
          return HealthResult(
            ok: true,
            statusCode: 200,
            via: label,
            latencyMs: ms,
            diagnosis: 'Worker 正常响应 200 OK（经由 $label，耗时 $ms ms）',
          );
        }
        if (statusCode == 500 && body.contains('1101')) {
          return HealthResult(
            ok: false,
            statusCode: 500,
            via: label,
            latencyMs: ms,
            diagnosis: 'Cloudflare 返回 Error 1101（脚本异常或触发平台拦截），建议更换 Worker 名称重部署。',
          );
        }
        if ((statusCode == 301 || statusCode == 308) && !useTls) {
          return HealthResult(
            ok: false,
            statusCode: statusCode,
            via: label,
            latencyMs: ms,
            diagnosis:
                'Cloudflare 返回 HTTP $statusCode 强制跳转 HTTPS：当前自定义域名开启了「始终使用 HTTPS」，请开启 443 TLS（推荐），或在 Cloudflare 后台关闭 Always Use HTTPS。',
          );
        }
        if (statusCode == 403 || statusCode == 404 || statusCode >= 520) {
          lastErr = '$label 返回 HTTP $statusCode';
          continue;
        }
        return HealthResult(
          ok: false,
          statusCode: statusCode,
          via: label,
          latencyMs: ms,
          diagnosis: '返回非预期状态码 HTTP $statusCode（$statusLine）',
        );
      } catch (e) {
        lastErr = '$label 连接失败（$e）';
      } finally {
        sock?.destroy();
      }
    }

    final hint = useTls && host.endsWith('.workers.dev')
        ? '所有入口均连接失败：免费 workers.dev 的 443 TLS 通常被阻断，请关闭 443 TLS 改用 80 端口或绑定自定义域名。'
        : '所有测试入口均未响应，最后错误：$lastErr';
    return HealthResult(ok: false, statusCode: 0, diagnosis: hint);
  }

  Future<List<SpeedResult>> speedtestNodes({
    required String host,
    required String userUuid,
    required String preferText,
    required bool useTls,
  }) async {
    final defaultPort = useTls ? 443 : 80;
    var entries = parsePreferEntries(preferText, defaultPort: defaultPort);
    if (entries.isEmpty) {
      entries = [PreferEntry(address: host, port: defaultPort, remark: '直连默认')];
    }

    return Future.wait(
      entries.map(
        (e) => _testSingleNode(
          entry: e,
          host: host,
          userUuid: userUuid,
          useTls: useTls,
        ),
      ),
    );
  }

  Future<SpeedResult> _testSingleNode({
    required PreferEntry entry,
    required String host,
    required String userUuid,
    required bool useTls,
  }) async {
    final sw = Stopwatch()..start();
    String ip;
    try {
      final resolved = await _resolvePreferredIp(entry.address);
      if (resolved == null) {
        return SpeedResult(
          address: entry.address,
          port: entry.port,
          remark: entry.remark,
          ip: '',
          ok: false,
          detail: 'DNS 无结果',
        );
      }
      ip = resolved;
    } catch (_) {
      return SpeedResult(
        address: entry.address,
        port: entry.port,
        remark: entry.remark,
        ip: '',
        ok: false,
        detail: 'DNS 解析失败',
      );
    }

    Socket? sock;
    try {
      final uidBytes = _uuidToBytes(userUuid);
      const targetHost = 'www.gstatic.com';
      final targetBytes = ascii.encode(targetHost);
      final httpPayload = ascii.encode(
        'GET /generate_204 HTTP/1.1\r\n'
        'Host: www.gstatic.com\r\n'
        'Connection: close\r\n\r\n',
      );

      final builder = BytesBuilder()
        ..addByte(0)
        ..add(uidBytes)
        ..addByte(0)
        ..addByte(1)
        ..add([0, 80])
        ..addByte(2)
        ..addByte(targetBytes.length)
        ..add(targetBytes)
        ..add(httpPayload);

      final earlyB64 = base64UrlEncode(builder.toBytes()).replaceAll('=', '');
      final rng = Random.secure();
      final wsKey = base64Encode(List<int>.generate(16, (_) => rng.nextInt(256)));

      sock = await _openSocket(
        ip,
        entry.port,
        host,
        useTls,
        const Duration(milliseconds: 4500),
      );
      sock.write(
        'GET / HTTP/1.1\r\n'
        'Host: $host\r\n'
        'User-Agent: $_browserUserAgent\r\n'
        'Upgrade: websocket\r\n'
        'Connection: Upgrade\r\n'
        'Sec-WebSocket-Key: $wsKey\r\n'
        'Sec-WebSocket-Version: 13\r\n'
        'Sec-WebSocket-Protocol: $earlyB64\r\n\r\n',
      );
      await sock.flush();

      final buf = await _readUntil(
        sock,
        timeout: const Duration(milliseconds: 4500),
        stopWhen: (data) =>
            data.length >= 16384 ||
            utf8.decode(data, allowMalformed: true).contains('204 No Content'),
      );
      final ms = sw.elapsedMilliseconds;
      final text = utf8.decode(buf, allowMalformed: true);
      if (text.contains('204 No Content')) {
        return SpeedResult(
          address: entry.address,
          port: entry.port,
          remark: entry.remark,
          ip: ip,
          ok: true,
          latencyMs: ms,
          detail: '连通 Google (204)',
        );
      }
      final firstLine = text.split('\r\n').first;
      return SpeedResult(
        address: entry.address,
        port: entry.port,
        remark: entry.remark,
        ip: ip,
        ok: false,
        detail: firstLine.isEmpty ? '无有效响应' : firstLine,
      );
    } on HandshakeException {
      return SpeedResult(
        address: entry.address,
        port: entry.port,
        remark: entry.remark,
        ip: ip,
        ok: false,
        detail: 'TLS 证书校验失败',
      );
    } on TlsException {
      return SpeedResult(
        address: entry.address,
        port: entry.port,
        remark: entry.remark,
        ip: ip,
        ok: false,
        detail: 'TLS 握手异常',
      );
    } on TimeoutException {
      return SpeedResult(
        address: entry.address,
        port: entry.port,
        remark: entry.remark,
        ip: ip,
        ok: false,
        detail: '连接超时',
      );
    } catch (e) {
      final msg = e.toString().contains('timed out') ? '连接超时' : '连接失败';
      return SpeedResult(
        address: entry.address,
        port: entry.port,
        remark: entry.remark,
        ip: ip,
        ok: false,
        detail: msg,
      );
    } finally {
      sock?.destroy();
    }
  }

  Future<List<int>> _readUntil(
    Socket sock, {
    required Duration timeout,
    required bool Function(List<int> buffer) stopWhen,
  }) async {
    final completer = Completer<List<int>>();
    final buffer = <int>[];
    late final StreamSubscription<Uint8List> sub;
    final timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        sub.cancel();
        completer.complete(buffer);
      }
    });

    sub = sock.listen(
      (chunk) {
        buffer.addAll(chunk);
        if (stopWhen(buffer) && !completer.isCompleted) {
          timer.cancel();
          sub.cancel();
          completer.complete(buffer);
        }
      },
      onDone: () {
        timer.cancel();
        if (!completer.isCompleted) completer.complete(buffer);
      },
      onError: (_) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete(buffer);
      },
      cancelOnError: true,
    );

    return completer.future;
  }

  List<int> _uuidToBytes(String uuidStr) {
    final hex = uuidStr.replaceAll('-', '').trim();
    final out = <int>[];
    for (var i = 0; i < 32; i += 2) {
      out.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return out;
  }
}
