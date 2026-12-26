import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';

import 'proxy_clients.dart';
import 'proxy_import_result.dart';
import 'url_validator.dart';
import 'win_shell_execute.dart';

const _channel = MethodChannel('mistport/native');

/// 只在 127.0.0.1 回环上临时提供当前配置的订阅服务：
/// - 路径带一次性随机 token，避免同机其他 App 顺手扫到；
/// - 显式返回 Content-Length + Connection: close + flush，并支持 HEAD 探测，避免 Go 客户端报 EOF；
/// - 导入后 300 秒自动关闭，不落盘、不联网、不经过任何远端服务器。
class LocalConfigServer {
  HttpServer? _server;
  String? _token;
  Map<String, String> _files = const {};
  Timer? _shutdown;

  Future<String?> serve(Map<String, String> files) async {
    try {
      var server = _server;
      if (server == null) {
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.idleTimeout = const Duration(seconds: 20);
        server.listen(_handle, onError: (Object _) {});
        _server = server;
      }
      _files = files;
      _token = _newToken();
      _shutdown?.cancel();
      _shutdown = Timer(const Duration(seconds: 300), stop);
      return 'http://127.0.0.1:${server.port}/m-$_token/';
    } catch (_) {
      return null;
    }
  }

  Future<void> _handle(HttpRequest req) async {
    try {
      final token = _token;
      final isHead = req.method == 'HEAD';
      final isGet = req.method == 'GET';
      String? body;
      String? fileName;
      if (token != null && (isGet || isHead)) {
        final prefix = '/m-$token/';
        if (req.uri.path.startsWith(prefix)) {
          fileName = req.uri.path.substring(prefix.length);
          body = _files[fileName];
        }
      }
      req.response.persistentConnection = false;
      req.response.headers.set(HttpHeaders.connectionHeader, 'close');
      if (body == null || fileName == null) {
        req.response.statusCode = HttpStatus.notFound;
        req.response.contentLength = 0;
        await req.response.close();
        return;
      }
      final bytes = utf8.encode(body);
      req.response.statusCode = HttpStatus.ok;
      req.response.headers.contentType = fileName.endsWith('.json')
          ? ContentType('application', 'json', charset: 'utf-8')
          : ContentType('text', 'plain', charset: 'utf-8');
      req.response.headers
          .set('Content-Disposition', 'inline; filename="$fileName"');
      req.response.headers.set('Cache-Control', 'no-store');
      req.response.contentLength = bytes.length;
      if (isGet) {
        req.response.add(bytes);
      }
      await req.response.flush();
      await req.response.close();
    } catch (_) {
      // 客户端提前断开等情况直接忽略
    }
  }

  void stop() {
    _shutdown?.cancel();
    _shutdown = null;
    _server?.close(force: true);
    _server = null;
    _files = const {};
    _token = null;
    if (Platform.isAndroid) {
      unawaited(_channel.invokeMethod<bool>('stopTransferService').catchError((_) => false));
    }
  }

  String _newToken() {
    final rng = Random.secure();
    final buf = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buf.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }
}

final _localServer = LocalConfigServer();

/// 每家客户端自己的唤起链接（只唤起选中的那一家）。
/// Android 端可附带精准包名，既走通用 `clash://` 协议又避免多客户端冲突弹选择器。
List<(String uri, String? androidPackage)> _candidateUris(
  ProxyClientSpec spec,
  String base,
) {
  final url = spec.usesSingBox
      ? '${base}singbox.json'
      : spec.usesVless
          ? '${base}vless.txt'
          : '${base}clash.yaml';
  final enc = Uri.encodeComponent(url);
  final name = Uri.encodeComponent('MistPort');
  return switch (spec.id) {
    'clashmeta' => [
        // 首选与主流机场完全一致的 clash:// + 官方包名直达，不弹选择器
        ('clash://install-config?url=$enc&name=$name', 'com.github.metacubex.clash.meta'),
        // 兼容改包名 / Alpha 版 Clash Meta
        ('clashmeta://install-config?url=$enc&name=$name', null),
        ('clash://install-config?url=$enc&name=$name', null),
      ],
    'clash' => [('clash://install-config?url=$enc&name=$name', null)],
    'flclash' => [('flclash://install-config?url=$enc&name=$name', null)],
    'clashmi' => [('clashmi://install-config?url=$enc&name=$name', null)],
    'clashverge' => [
        ('clash-verge://install-config?url=$enc&name=$name', null),
        ('clash://install-config?url=$enc&name=$name', null),
      ],
    'clashbox' => [
        ('clashbox://install-config?url=$enc&name=$name', null),
        ('clash://install-config?url=$enc&name=$name', null),
      ],
    'v2rayng' => [
        ('v2rayng://install-sub?url=$enc', null),
        ('v2rayng://install-config?url=$enc', null),
      ],
    'singbox' => [('sing-box://import-remote-profile?url=$enc#$name', null)],
    _ => <(String, String?)>[],
  };
}

/// Android / Windows / macOS / Linux：按 [client] 单独唤起对应客户端导入配置（不复制、不落盘、不经过远端服务器）。
Future<ProxyImportResult> importProfileToClient({
  required String client,
  required String clashYaml,
  required String vlessSub,
  required String singBoxJson,
}) async {
  ProxyClientSpec? spec;
  for (final item in proxyClients) {
    if (item.id == client) {
      spec = item;
      break;
    }
  }
  if (spec == null) {
    return const ProxyImportResult(message: 'no-app');
  }
  final here = _currentOs();
  if (here == null || !spec.platforms.contains(here)) {
    return const ProxyImportResult(message: 'no-app');
  }

  final file = spec.usesSingBox
      ? 'singbox.json'
      : spec.usesVless
          ? 'vless.txt'
          : 'clash.yaml';
  final body = spec.usesSingBox
      ? singBoxJson
      : spec.usesVless
          ? vlessSub
          : clashYaml;
  final base = await _localServer.serve({file: body});
  if (base == null) {
    return const ProxyImportResult(message: 'server-failed');
  }

  // Android 启动 90 秒短时前台保活服务，防止退后台后被国产 ROM 省电冻结导致 Clash Meta 报 EOF
  if (Platform.isAndroid) {
    try {
      await _channel.invokeMethod<bool>('startTransferService');
    } catch (_) {}
  }

  try {
    for (final (uri, androidPkg) in _candidateUris(spec, base)) {
      final opened = Platform.isAndroid
          ? await _channel.invokeMethod<bool>('openUri', {
              'uri': uri,
              'package': ?androidPkg,
            })
          : await _openUriDesktop(uri);
      if (opened == true) {
        return ProxyImportResult(app: spec.id);
      }
    }
    _localServer.stop();
    return const ProxyImportResult(message: 'no-app');
  } on MissingPluginException {
    _localServer.stop();
    return const ProxyImportResult(message: 'no-channel');
  } catch (_) {
    _localServer.stop();
    return const ProxyImportResult(message: 'failed');
  }
}

ClientOs? _currentOs() {
  if (Platform.isAndroid) return ClientOs.android;
  if (Platform.isWindows) return ClientOs.windows;
  if (Platform.isMacOS) return ClientOs.macos;
  if (Platform.isLinux) return ClientOs.linux;
  return null;
}

/// 桌面端唤起自定义 scheme：Windows 走原生 ShellExecuteW（绕过 cmd.exe，防止 `&` 截断或命令注入），
/// macOS 走 open，Linux 走 xdg-open。
Future<bool> _openUriDesktop(String uri) async {
  if (!isSafeProxyImportUri(uri)) return false;
  try {
    if (Platform.isWindows) {
      return shellExecuteOpen(uri);
    }
    if (Platform.isMacOS) {
      final res = await Process.run('open', [uri]);
      return res.exitCode == 0;
    }
    if (Platform.isLinux) {
      final res = await Process.run('xdg-open', [uri]);
      return res.exitCode == 0;
    }
  } catch (_) {}
  return false;
}
