import 'dart:convert';
import 'dart:io';

import '../config.dart';
import 'models.dart';
import 'node_generator.dart';

class CloudflareApiException implements Exception {
  const CloudflareApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Cloudflare REST API 原生实现（Android / Windows 使用纯 dart:io 直连）。
class CloudflareApiService {
  static const _baseUrl = 'https://api.cloudflare.com/client/v4';

  Future<Map<String, dynamic>> _request(
    String apiToken,
    String method,
    String path, {
    Map<String, dynamic>? jsonBody,
    List<int>? rawBody,
    String? contentType,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final uri = Uri.parse('$_baseUrl$path');
      final req = await client.openUrl(method, uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${apiToken.trim()}');
      req.headers.set(HttpHeaders.userAgentHeader, 'cf-proxy-flutter/1.0');

      if (jsonBody != null) {
        final bytes = utf8.encode(jsonEncode(jsonBody));
        req.headers.contentType = ContentType.json;
        req.headers.contentLength = bytes.length;
        req.add(bytes);
      } else if (rawBody != null) {
        if (contentType != null) {
          req.headers.set(HttpHeaders.contentTypeHeader, contentType);
        }
        req.headers.contentLength = rawBody.length;
        req.add(rawBody);
      }

      final resp = await req.close().timeout(const Duration(seconds: 30));
      final bodyText = await resp.transform(utf8.decoder).join();
      Map<String, dynamic> decoded;
      try {
        decoded = jsonDecode(bodyText) as Map<String, dynamic>;
      } catch (_) {
        throw CloudflareApiException('HTTP ${resp.statusCode}: $bodyText');
      }

      if (resp.statusCode < 200 || resp.statusCode >= 300 || decoded['success'] != true) {
        final errors = (decoded['errors'] as List?) ?? const [];
        final msg = errors
            .map((e) => '[${e['code']}] ${e['message']}')
            .join('; ');
        throw CloudflareApiException(
          'HTTP ${resp.statusCode}: ${msg.isNotEmpty ? msg : bodyText}',
        );
      }
      return decoded;
    } on SocketException catch (e) {
      throw CloudflareApiException('无法连接 api.cloudflare.com：${e.message}');
    } on CloudflareApiException {
      rethrow;
    } catch (e) {
      throw CloudflareApiException('请求异常：$e');
    } finally {
      client.close(force: true);
    }
  }

  Future<List<CfAccount>> inspectAccounts(
    String apiToken, {
    String manualAccountId = '',
  }) async {
    List<Map<String, String>> rawAccounts = [];
    try {
      final data = await _request(apiToken, 'GET', '/accounts?per_page=20');
      final list = (data['result'] as List?) ?? const [];
      rawAccounts = [
        for (final item in list)
          {
            'id': item['id'].toString(),
            'name': (item['name'] ?? item['id']).toString(),
          },
      ];
    } on CloudflareApiException {
      if (manualAccountId.trim().isEmpty) rethrow;
      rawAccounts = [
        {'id': manualAccountId.trim(), 'name': manualAccountId.trim()},
      ];
    }

    if (rawAccounts.isEmpty && manualAccountId.trim().isNotEmpty) {
      rawAccounts = [
        {'id': manualAccountId.trim(), 'name': manualAccountId.trim()},
      ];
    }
    if (rawAccounts.isEmpty) {
      throw const CloudflareApiException(
        '未查询到可用账户，请确认 Token 包含账户读取权限，或手动填写 Account ID。',
      );
    }

    final result = <CfAccount>[];
    for (final acc in rawAccounts) {
      final accId = acc['id']!;
      final subdomain = await getWorkersSubdomain(apiToken, accId);
      final zones = await listZones(apiToken, accId);
      result.add(
        CfAccount(
          id: accId,
          name: acc['name']!,
          workersSubdomain: subdomain,
          zones: zones,
        ),
      );
    }
    return result;
  }

  Future<String> getWorkersSubdomain(String apiToken, String accountId) async {
    try {
      final data = await _request(
        apiToken,
        'GET',
        '/accounts/$accountId/workers/subdomain',
      );
      final res = data['result'] as Map<String, dynamic>?;
      return (res?['subdomain'] ?? '').toString();
    } catch (_) {
      return '';
    }
  }

  /// 全新 Cloudflare 账号尚未开通 workers.dev 子域名时，尝试通过官方 API 自动初始化。
  Future<String> _ensureWorkersSubdomain(
    String apiToken,
    String accountId, {
    String existingSubdomain = '',
  }) async {
    var sub = existingSubdomain.trim();
    if (sub.isNotEmpty) return sub;

    sub = await getWorkersSubdomain(apiToken, accountId);
    if (sub.isNotEmpty) return sub;

    final accPrefix = accountId
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final shortId = accPrefix.length >= 8 ? accPrefix.substring(0, 8) : accPrefix;
    final candidates = <String>[
      if (shortId.isNotEmpty) 'mp-$shortId',
      'mp-${generateUuidV4().replaceAll('-', '').substring(0, 10)}',
    ];

    for (final candidate in candidates) {
      try {
        final data = await _request(
          apiToken,
          'PUT',
          '/accounts/$accountId/workers/subdomain',
          jsonBody: {'subdomain': candidate},
        );
        final res = data['result'] as Map<String, dynamic>?;
        final created = (res?['subdomain'] ?? '').toString().trim();
        if (created.isNotEmpty) return created;
      } catch (_) {
        // 可能重名或账号需先在后台激活，继续尝试下一个候选或走回退查询
      }
    }
    return getWorkersSubdomain(apiToken, accountId);
  }

  Future<List<CfZone>> listZones(String apiToken, String accountId) async {
    try {
      final q = Uri(queryParameters: {
        'account.id': accountId,
        'status': 'active',
        'per_page': '50',
      }).query;
      final data = await _request(apiToken, 'GET', '/zones?$q');
      final list = (data['result'] as List?) ?? const [];
      return [
        for (final z in list)
          CfZone(id: z['id'].toString(), name: z['name'].toString()),
      ];
    } catch (_) {
      return const [];
    }
  }

  static final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static const _excludedBindingNames = {
    'SESSION_SECRET',
    'PRESETS_KV',
    'ADMIN_SECRET',
    'GITHUB_CLIENT_ID',
  };

  /// 拉取账号下由 MistPort 部署（或兼容带标准 UUID 变量）的节点 Worker，自动屏蔽其他业务 Worker 防误删。
  Future<List<CfWorkerItem>> listMistPortWorkers(
    String apiToken,
    String accountId, {
    String workersSubdomain = '',
  }) async {
    final scriptsResp = await _request(
      apiToken,
      'GET',
      '/accounts/$accountId/workers/scripts',
    );
    final rawScripts = (scriptsResp['result'] as List?) ?? const [];
    if (rawScripts.isEmpty) return const [];

    // 拉取自定义域名映射：service -> [hostname]
    final domainsByService = <String, List<String>>{};
    try {
      final domResp = await _request(
        apiToken,
        'GET',
        '/accounts/$accountId/workers/domains',
      );
      for (final item in (domResp['result'] as List?) ?? const []) {
        if (item is! Map<String, dynamic>) continue;
        final svc = (item['service'] ?? '').toString();
        final host = (item['hostname'] ?? '').toString();
        if (svc.isNotEmpty && host.isNotEmpty) {
          domainsByService.putIfAbsent(svc, () => []).add(host);
        }
      }
    } catch (_) {
      // 无域名权限或未绑定自定义域时忽略
    }

    var sub = workersSubdomain.trim();
    if (sub.isEmpty) {
      sub = await getWorkersSubdomain(apiToken, accountId);
    }

    final limited = rawScripts.take(25).toList();
    final items = await Future.wait(
      limited.map((raw) async {
        if (raw is! Map<String, dynamic>) return null;
        final name = (raw['id'] ?? '').toString().trim();
        if (name.isEmpty) return null;
        final modifiedOn = (raw['modified_on'] ?? '').toString();
        try {
          final settingsResp = await _request(
            apiToken,
            'GET',
            '/accounts/$accountId/workers/scripts/$name/settings',
          );
          final res = settingsResp['result'] as Map<String, dynamic>?;
          final bindings = (res?['bindings'] as List?) ?? const [];

          var hasMistPortTag = false;
          var uuidVal = '';
          var proxyIpVal = '';
          var tplVer = '';
          for (final b in bindings) {
            if (b is! Map<String, dynamic>) continue;
            final bName = (b['name'] ?? '').toString();
            if (_excludedBindingNames.contains(bName)) {
              return null;
            }
            if (b['type'] == 'plain_text') {
              final text = (b['text'] ?? '').toString().trim();
              if (bName == 'MISTPORT' && text == '1') {
                hasMistPortTag = true;
              } else if (bName == 'UUID') {
                uuidVal = text.toLowerCase();
              } else if (bName == 'PROXYIP') {
                proxyIpVal = text;
              } else if (bName == 'MISTPORT_TPL') {
                tplVer = text;
              }
            }
          }

          final isNode = hasMistPortTag || _uuidRegex.hasMatch(uuidVal);
          if (!isNode || uuidVal.isEmpty) return null;

          return CfWorkerItem(
            scriptName: name,
            uuid: uuidVal,
            proxyIp: proxyIpVal,
            customDomains: domainsByService[name] ?? const [],
            workersDevHost: sub.isNotEmpty ? '$name.$sub.workers.dev' : '',
            modifiedOn: modifiedOn,
            templateVersion: tplVer,
          );
        } catch (_) {
          return null;
        }
      }),
    );

    final result = items.whereType<CfWorkerItem>().toList();
    result.sort((a, b) => b.modifiedOn.compareTo(a.modifiedOn));
    return result;
  }

  Future<void> deleteWorker(
    String apiToken,
    String accountId,
    String scriptName,
  ) async {
    await _request(
      apiToken,
      'DELETE',
      '/accounts/$accountId/workers/scripts/$scriptName',
    );
  }

  /// 仅原地升级已有 MistPort Worker 的内核脚本与版本标记，100% 保留原有 UUID、PROXYIP 与域名绑定。
  Future<void> upgradeWorkerScript({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required String userUuid,
    required String proxyIp,
  }) async {
    await _uploadScript(
      apiToken: apiToken,
      accountId: accountId,
      scriptName: scriptName,
      jsCode: jsCode,
      userUuid: userUuid,
      proxyIp: proxyIp,
    );
  }

  Future<void> _uploadScript({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required String userUuid,
    required String proxyIp,
  }) async {
    final bindings = <Map<String, String>>[
      {'type': 'plain_text', 'name': 'MISTPORT', 'text': '1'},
      {'type': 'plain_text', 'name': 'MISTPORT_TPL', 'text': AppConfig.workerTemplateVersion},
      {'type': 'plain_text', 'name': 'UUID', 'text': userUuid},
      if (proxyIp.trim().isNotEmpty)
        {'type': 'plain_text', 'name': 'PROXYIP', 'text': proxyIp.trim()},
    ];

    final metadata = jsonEncode({
      'main_module': 'worker.js',
      'compatibility_date': '2025-01-01',
      'bindings': bindings,
    });

    final boundary = '----CfProxyBoundary${generateUuidV4().replaceAll('-', '')}';
    final bodyStr = '--$boundary\r\n'
        'Content-Disposition: form-data; name="metadata"\r\n'
        'Content-Type: application/json\r\n\r\n'
        '$metadata\r\n'
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="worker.js"; filename="worker.js"\r\n'
        'Content-Type: application/javascript+module\r\n\r\n'
        '$jsCode\r\n'
        '--$boundary--\r\n';

    await _request(
      apiToken,
      'PUT',
      '/accounts/$accountId/workers/scripts/$scriptName',
      rawBody: utf8.encode(bodyStr),
      contentType: 'multipart/form-data; boundary=$boundary',
    );
  }

  Future<String> deployAndBind({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required String userUuid,
    required String proxyIp,
    required bool isCustomDomain,
    required String zoneId,
    required String customHostname,
    required String existingSubdomain,
  }) async {
    await _uploadScript(
      apiToken: apiToken,
      accountId: accountId,
      scriptName: scriptName,
      jsCode: jsCode,
      userUuid: userUuid,
      proxyIp: proxyIp,
    );

    if (isCustomDomain) {
      if (zoneId.isEmpty || customHostname.isEmpty) {
        throw const CloudflareApiException('自定义域名模式下请先选择托管域名');
      }
      await _request(
        apiToken,
        'PUT',
        '/accounts/$accountId/workers/domains',
        jsonBody: {
          'zone_id': zoneId,
          'hostname': customHostname,
          'service': scriptName,
          'environment': 'production',
        },
      );
      return customHostname;
    }

    final sub = await _ensureWorkersSubdomain(
      apiToken,
      accountId,
      existingSubdomain: existingSubdomain,
    );
    if (sub.isEmpty) {
      throw const CloudflareApiException(
        'Worker 已上传，但账号尚未初始化 workers.dev 子域名。请先登录 Cloudflare 后台点开一次左侧「Workers 和 Pages」页面完成自动初始化，再回来重试，或改用自定义域名。',
      );
    }
    await _request(
      apiToken,
      'POST',
      '/accounts/$accountId/workers/scripts/$scriptName/subdomain',
      jsonBody: {'enabled': true},
    );
    return '$scriptName.$sub.workers.dev';
  }
}
