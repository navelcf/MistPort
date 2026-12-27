import 'dart:convert';
import 'dart:io';

import '../config.dart';
import 'models.dart';
import 'node_generator.dart';
import 'worker_matcher.dart';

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

  /// 严格只拉取带显式 `MISTPORT=1` 标记的节点 Worker，绝不误认或误改账号里其他业务 Worker。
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
          final audit = classifyWorkerBindings(bindings);
          if (!audit.isMistPortNode) return null;

          return CfWorkerItem(
            scriptName: name,
            uuid: audit.uuid,
            proxyIp: audit.proxyIp,
            customDomains: domainsByService[name] ?? const [],
            workersDevHost: sub.isNotEmpty ? '$name.$sub.workers.dev' : '',
            modifiedOn: modifiedOn,
            templateVersion: audit.templateVersion,
            canAutoUpgrade: audit.canSafeAutoUpgrade,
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

  /// 查询单个 Cloudflare 账号的今日 Workers 免费额度消耗与各节点详细统计（GraphQL Analytics API）。
  /// 需 Token 包含 `Account Analytics: Read` 只读权限；若缺权限优雅返回 `permissionMissing: true`，绝不阻断主流程。
  Future<AccountQuotaSnapshot> fetchAccountQuota(
    String apiToken,
    String accountId,
  ) async {
    final nowUtc = DateTime.now().toUtc();
    final todayStart = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day);
    final last24hStart = nowUtc.subtract(const Duration(hours: 24));

    const query = r'''
query MistPortQuota($accountTag: String!, $todayStart: Time!, $last24hStart: Time!, $now: Time!) {
  viewer {
    accounts(filter: { accountTag: $accountTag }) {
      todayByScript: workersInvocationsAdaptive(
        limit: 100
        filter: { datetime_geq: $todayStart, datetime_leq: $now }
      ) {
        dimensions { scriptName }
        sum { requests errors subrequests }
        quantiles { cpuTimeP50 }
      }
      last24hByHour: workersInvocationsAdaptive(
        limit: 500
        filter: { datetime_geq: $last24hStart, datetime_leq: $now }
      ) {
        dimensions { scriptName datetimeHour }
        sum { requests }
      }
    }
  }
}
''';

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.postUrl(Uri.parse('$_baseUrl/graphql'));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${apiToken.trim()}');
      req.headers.set(HttpHeaders.userAgentHeader, 'cf-proxy-flutter/1.0');
      req.headers.contentType = ContentType.json;
      final bytes = utf8.encode(jsonEncode({
        'query': query,
        'variables': {
          'accountTag': accountId,
          'todayStart': todayStart.toIso8601String(),
          'last24hStart': last24hStart.toIso8601String(),
          'now': nowUtc.toIso8601String(),
        },
      }));
      req.headers.contentLength = bytes.length;
      req.add(bytes);

      final resp = await req.close().timeout(const Duration(seconds: 20));
      final bodyText = await resp.transform(utf8.decoder).join();
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        return AccountQuotaSnapshot(
          accountId: accountId,
          fetchedAt: nowUtc,
          permissionMissing: true,
        );
      }
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        return AccountQuotaSnapshot(
          accountId: accountId,
          fetchedAt: nowUtc,
          errorMessage: 'HTTP ${resp.statusCode}',
        );
      }
      final decoded = jsonDecode(bodyText) as Map<String, dynamic>;
      return parseAccountQuotaGraphql(
        accountId: accountId,
        decoded: decoded,
        nowUtc: nowUtc,
      );
    } catch (e) {
      return AccountQuotaSnapshot(
        accountId: accountId,
        fetchedAt: nowUtc,
        errorMessage: e.toString(),
      );
    } finally {
      client.close(force: true);
    }
  }

  /// 仅原地升级已有显式 MistPort Worker 的内核脚本与版本标记：
  /// 升级前复核最新 settings，完整保留所有额外 plain_text 绑定；
  /// 若发现非 MistPort 节点或存在不可回写的机密/资源绑定，返回 false 跳过升级绝不丢弃绑定。
  Future<bool> upgradeWorkerScript({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required String userUuid,
    required String proxyIp,
  }) async {
    final settingsResp = await _request(
      apiToken,
      'GET',
      '/accounts/$accountId/workers/scripts/$scriptName/settings',
    );
    final res = settingsResp['result'] as Map<String, dynamic>?;
    final existingBindings = (res?['bindings'] as List?) ?? const [];
    final mergedBindings = buildUpgradedBindings(
      existingBindings: existingBindings,
      userUuid: userUuid,
      proxyIp: proxyIp,
      templateVersion: AppConfig.workerTemplateVersion,
    );
    if (mergedBindings == null) return false;

    await _uploadScript(
      apiToken: apiToken,
      accountId: accountId,
      scriptName: scriptName,
      jsCode: jsCode,
      bindings: mergedBindings,
    );
    return true;
  }

  Future<void> _uploadScript({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required List<Map<String, String>> bindings,
  }) async {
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
    final bindings = <Map<String, String>>[
      {'type': 'plain_text', 'name': 'MISTPORT', 'text': '1'},
      {'type': 'plain_text', 'name': 'MISTPORT_TPL', 'text': AppConfig.workerTemplateVersion},
      {'type': 'plain_text', 'name': 'UUID', 'text': userUuid},
      if (proxyIp.trim().isNotEmpty)
        {'type': 'plain_text', 'name': 'PROXYIP', 'text': proxyIp.trim()},
    ];
    await _uploadScript(
      apiToken: apiToken,
      accountId: accountId,
      scriptName: scriptName,
      jsCode: jsCode,
      bindings: bindings,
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
