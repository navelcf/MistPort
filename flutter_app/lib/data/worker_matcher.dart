/// MistPort Worker 识别与安全升级的纯 Dart 判定逻辑（无 IO 依赖，便于单测）。
library;

const Set<String> _excludedBindingNames = {
  'SESSION_SECRET',
  'PRESETS_KV',
  'ADMIN_SECRET',
  'GITHUB_CLIENT_ID',
};

const Set<String> _managedBindingNames = {
  'MISTPORT',
  'MISTPORT_TPL',
  'UUID',
  'PROXYIP',
};

class WorkerBindingAudit {
  const WorkerBindingAudit({
    required this.hasMistPortTag,
    required this.hasExcludedBinding,
    required this.hasOpaqueBindings,
    required this.uuid,
    required this.proxyIp,
    required this.templateVersion,
    required this.extraPlainBindings,
  });

  final bool hasMistPortTag;
  final bool hasExcludedBinding;

  /// 是否存在无法原样回写的绑定（如 secret_text、kv_namespace、d1、r2 等）。
  final bool hasOpaqueBindings;
  final String uuid;
  final String proxyIp;
  final String templateVersion;

  /// 除 MistPort 核心 4 项之外的普通明文绑定，升级时需原样保留。
  final List<Map<String, String>> extraPlainBindings;

  /// 严格只认显式 `MISTPORT=1` 标记，绝不凭“恰好有 UUID 变量”误判第三方业务 Worker。
  bool get isMistPortNode =>
      hasMistPortTag && !hasExcludedBinding && uuid.isNotEmpty;

  /// 仅当明确是 MistPort 节点且没有任何不可回写的机密/资源绑定时，才允许自动升级。
  bool get canSafeAutoUpgrade => isMistPortNode && !hasOpaqueBindings;
}

WorkerBindingAudit classifyWorkerBindings(List<dynamic> bindings) {
  var hasMistPortTag = false;
  var hasExcluded = false;
  var hasOpaque = false;
  var uuidVal = '';
  var proxyIpVal = '';
  var tplVer = '';
  final extraPlain = <Map<String, String>>[];

  for (final raw in bindings) {
    if (raw is! Map) continue;
    final bName = (raw['name'] ?? '').toString().trim();
    final bType = (raw['type'] ?? '').toString().trim();
    if (bName.isEmpty) continue;

    if (_excludedBindingNames.contains(bName)) {
      hasExcluded = true;
      continue;
    }

    if (bType == 'plain_text') {
      final text = (raw['text'] ?? '').toString();
      final trimmed = text.trim();
      if (bName == 'MISTPORT') {
        if (trimmed == '1') hasMistPortTag = true;
      } else if (bName == 'UUID') {
        uuidVal = trimmed.toLowerCase();
      } else if (bName == 'PROXYIP') {
        proxyIpVal = trimmed;
      } else if (bName == 'MISTPORT_TPL') {
        tplVer = trimmed;
      } else {
        extraPlain.add({'type': 'plain_text', 'name': bName, 'text': text});
      }
    } else if (!_managedBindingNames.contains(bName)) {
      // secret_text / kv_namespace / d1 / r2 等无法从 settings 完整回写，必须标记
      hasOpaque = true;
    } else {
      // 核心字段本身若是 secret_text（例如用户把 UUID 改成了机密变量）同样不可盲目改写
      hasOpaque = true;
    }
  }

  return WorkerBindingAudit(
    hasMistPortTag: hasMistPortTag,
    hasExcludedBinding: hasExcluded,
    hasOpaqueBindings: hasOpaque,
    uuid: uuidVal,
    proxyIp: proxyIpVal,
    templateVersion: tplVer,
    extraPlainBindings: extraPlain,
  );
}

/// 为安全自动升级构造完整的 bindings：
/// - 必须通过 [WorkerBindingAudit.canSafeAutoUpgrade]（显式 `MISTPORT=1` 且无不可回写绑定）；
/// - 保留全部已有 `plain_text` 额外绑定；
/// - 若不安全则返回 `null`，调用方应跳过升级并保留原 Worker 不动。
List<Map<String, String>>? buildUpgradedBindings({
  required List<dynamic> existingBindings,
  required String userUuid,
  required String proxyIp,
  required String templateVersion,
}) {
  final audit = classifyWorkerBindings(existingBindings);
  if (!audit.canSafeAutoUpgrade) return null;

  return <Map<String, String>>[
    {'type': 'plain_text', 'name': 'MISTPORT', 'text': '1'},
    {'type': 'plain_text', 'name': 'MISTPORT_TPL', 'text': templateVersion},
    {'type': 'plain_text', 'name': 'UUID', 'text': userUuid.trim().toLowerCase()},
    if (proxyIp.trim().isNotEmpty)
      {'type': 'plain_text', 'name': 'PROXYIP', 'text': proxyIp.trim()},
    ...audit.extraPlainBindings,
  ];
}
