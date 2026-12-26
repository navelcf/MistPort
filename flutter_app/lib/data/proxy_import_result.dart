/// 一键唤起代理 App 导入 Clash 配置的结果。
/// [app] 非空 = 成功唤起的客户端短名（clashmeta / mihomo / clash / flclash）。
/// [message] 失败原因键（not-android / no-app / server-failed / no-channel / failed）。
class ProxyImportResult {
  const ProxyImportResult({this.app, this.message});
  final String? app;
  final String? message;

  bool get ok => app != null;
}
