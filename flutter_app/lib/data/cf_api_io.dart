import 'dart:convert';
import 'dart:io';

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

    await _request(
      apiToken,
      'POST',
      '/accounts/$accountId/workers/scripts/$scriptName/subdomain',
      jsonBody: {'enabled': true},
    );
    var sub = existingSubdomain;
    if (sub.isEmpty) {
      sub = await getWorkersSubdomain(apiToken, accountId);
    }
    if (sub.isEmpty) {
      throw const CloudflareApiException(
        'Worker 已上传，但尚未初始化 workers.dev 子域名。请先在 Cloudflare 后台 Workers 页面点一次初始化，或改用自定义域名。',
      );
    }
    return '$scriptName.$sub.workers.dev';
  }
}
