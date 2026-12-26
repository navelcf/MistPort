import 'models.dart';
import 'web_bridge.dart';

class CloudflareApiException implements Exception {
  const CloudflareApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Chrome Web 预览模式实现：自动转发给本机 127.0.0.1:8765 (app.py) 绕过浏览器 CORS。
class CloudflareApiService {
  Future<List<CfAccount>> inspectAccounts(
    String apiToken, {
    String manualAccountId = '',
  }) async {
    try {
      final data = await postLocalBridge('/api/inspect', {
        'api_token': apiToken.trim(),
        'account_id': manualAccountId.trim(),
      });
      if (data['ok'] != true) {
        throw CloudflareApiException((data['error'] ?? '读取失败').toString());
      }
      final list = (data['accounts'] as List?) ?? const [];
      return [
        for (final acc in list)
          CfAccount(
            id: acc['id'].toString(),
            name: acc['name'].toString(),
            workersSubdomain: (acc['workers_subdomain'] ?? '').toString(),
            zones: [
              for (final z in (acc['zones'] as List?) ?? const [])
                CfZone(id: z['id'].toString(), name: z['name'].toString()),
            ],
          ),
      ];
    } on CloudflareApiException {
      rethrow;
    } catch (e) {
      throw CloudflareApiException(e.toString());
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
    try {
      final data = await postLocalBridge('/api/deploy', {
        'api_token': apiToken.trim(),
        'account_id': accountId,
        'script_name': scriptName,
        'uuid': userUuid,
        'proxy_ip': proxyIp,
        'domain_mode': isCustomDomain ? 'custom' : 'workers_dev',
        'zone_id': zoneId,
        'custom_hostname': customHostname,
        'prefer_text': '',
        'use_tls': isCustomDomain,
      });
      if (data['ok'] != true) {
        throw CloudflareApiException((data['error'] ?? '部署失败').toString());
      }
      return data['host'].toString();
    } on CloudflareApiException {
      rethrow;
    } catch (e) {
      throw CloudflareApiException(e.toString());
    }
  }
}
