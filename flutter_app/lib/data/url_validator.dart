/// 外部链接与代理客户端唤起 URI 的安全白名单校验（纯 Dart，零依赖）。
library;

final _controlOrSpaceRe = RegExp(r'[\x00-\x1F\x7F\s]');

/// 校验来自本地或网络的网页链接是否安全可打开：
/// - 仅允许 `https`（禁止 `http`/`file`/`javascript`/命令注入字符）；
/// - 若传入 [allowedHosts]，严格校验 host 精确匹配或为其合法子域名。
bool isSafeExternalWebUrl(String raw, {Set<String>? allowedHosts}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || _controlOrSpaceRe.hasMatch(trimmed)) return false;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || uri.scheme.toLowerCase() != 'https') {
    return false;
  }
  final host = uri.host.toLowerCase();
  if (host.isEmpty || uri.userInfo.isNotEmpty) return false;
  if (allowedHosts != null && allowedHosts.isNotEmpty) {
    final matched = allowedHosts.any((allowed) {
      final a = allowed.toLowerCase().trim();
      return host == a || host.endsWith('.$a');
    });
    if (!matched) return false;
  }
  return true;
}

const Set<String> allowedProxyImportSchemes = {
  'clash',
  'clashmeta',
  'flclash',
  'clashmi',
  'clash-verge',
  'clashbox',
  'v2rayng',
  'sing-box',
};

/// 校验代理客户端一键导入 URI：仅允许已知白名单 scheme，拒绝控制字符与空白。
bool isSafeProxyImportUri(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || _controlOrSpaceRe.hasMatch(trimmed)) return false;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme) return false;
  return allowedProxyImportSchemes.contains(uri.scheme.toLowerCase());
}
