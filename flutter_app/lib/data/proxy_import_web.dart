import 'proxy_import_result.dart';

/// Web 预览模式没有本地回环服务与原生 Intent，直接返回不支持。
Future<ProxyImportResult> importProfileToClient({
  required String client,
  required String clashYaml,
  required String vlessSub,
  required String singBoxJson,
}) async {
  return const ProxyImportResult(message: 'not-android');
}
