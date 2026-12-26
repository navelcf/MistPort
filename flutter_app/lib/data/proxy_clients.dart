/// 客户端运行平台。UI 上合并成三类徽标：安卓 / 电脑 / 鸿蒙。
/// （iOS 不走一键导入：iPhone / iPad 请用「保存 clash.yaml」导出配置文件手动导入。）
enum ClientOs { android, windows, macos, linux, harmony }

/// 「一键导入客户端」列表：2 列格子。[platforms] 标明运行平台，[logoAsset] 是客户端真实图标。
class ProxyClientSpec {
  const ProxyClientSpec(
    this.id,
    this.label, {
    required this.logoAsset,
    required this.platforms,
    this.usesVless = false,
    this.usesSingBox = false,
  });

  final String id;
  final String label;

  /// 客户端真实图标（PNG）。
  final String logoAsset;
  final Set<ClientOs> platforms;

  /// 订阅内容用 v2rayNG 风格的 Base64 VLESS 列表。
  final bool usesVless;

  /// 订阅内容用 sing-box JSON。
  final bool usesSingBox;
}

const proxyClients = <ProxyClientSpec>[
  ProxyClientSpec(
    'clashmeta',
    'Clash Meta',
    logoAsset: 'assets/clients/clash_meta.png',
    platforms: {ClientOs.android},
  ),
  ProxyClientSpec(
    'v2rayng',
    'v2rayNG',
    logoAsset: 'assets/clients/v2rayng.png',
    platforms: {ClientOs.android},
    usesVless: true,
  ),
  ProxyClientSpec(
    'singbox',
    'sing-box VT',
    logoAsset: 'assets/clients/singbox.png',
    platforms: {
      ClientOs.android,
      ClientOs.windows,
      ClientOs.macos,
      ClientOs.linux,
    },
    usesSingBox: true,
  ),
  ProxyClientSpec(
    'clashmi',
    'Clash Mi',
    logoAsset: 'assets/clients/clash_mi.png',
    platforms: {
      ClientOs.android,
      ClientOs.windows,
      ClientOs.macos,
      ClientOs.linux,
    },
  ),
  ProxyClientSpec(
    'flclash',
    'FlClash',
    logoAsset: 'assets/clients/flclash.png',
    platforms: {
      ClientOs.android,
      ClientOs.windows,
      ClientOs.macos,
      ClientOs.linux,
    },
  ),
  ProxyClientSpec(
    'clashverge',
    'Clash Verge',
    logoAsset: 'assets/clients/clash_verge.png',
    platforms: {ClientOs.windows, ClientOs.macos, ClientOs.linux},
  ),
  ProxyClientSpec(
    'clashbox',
    'Clash Box',
    logoAsset: 'assets/clients/clash_box.png',
    platforms: {ClientOs.harmony},
  ),
];
