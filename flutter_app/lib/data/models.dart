/// CF-Proxy 领域数据模型（不可变）。
library;

class CfZone {
  const CfZone({required this.id, required this.name});

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory CfZone.fromJson(Map<String, dynamic> json) => CfZone(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
      );
}

class CfWorkerItem {
  const CfWorkerItem({
    required this.scriptName,
    required this.uuid,
    this.proxyIp = '',
    this.customDomains = const [],
    this.workersDevHost = '',
    this.modifiedOn = '',
    this.templateVersion = '',
    this.canAutoUpgrade = false,
  });

  final String scriptName;
  final String uuid;
  final String proxyIp;
  final List<String> customDomains;
  final String workersDevHost;
  final String modifiedOn;
  final String templateVersion;

  /// 是否允许自动原地升级（存在用户自定义机密/KV/D1 等不可回写绑定时为 false）。
  final bool canAutoUpgrade;

  String get preferredHost =>
      customDomains.isNotEmpty ? customDomains.first : workersDevHost;

  bool get useTls => customDomains.isNotEmpty;

  bool get hasProxyFallback => proxyIp.trim().isNotEmpty;

  CfWorkerItem copyWith({
    String? templateVersion,
    String? modifiedOn,
    bool? canAutoUpgrade,
  }) =>
      CfWorkerItem(
        scriptName: scriptName,
        uuid: uuid,
        proxyIp: proxyIp,
        customDomains: customDomains,
        workersDevHost: workersDevHost,
        modifiedOn: modifiedOn ?? this.modifiedOn,
        templateVersion: templateVersion ?? this.templateVersion,
        canAutoUpgrade: canAutoUpgrade ?? this.canAutoUpgrade,
      );

  Map<String, dynamic> toJson() => {
        'scriptName': scriptName,
        'uuid': uuid,
        'proxyIp': proxyIp,
        'customDomains': customDomains,
        'workersDevHost': workersDevHost,
        'modifiedOn': modifiedOn,
        'templateVersion': templateVersion,
        'canAutoUpgrade': canAutoUpgrade,
      };

  factory CfWorkerItem.fromJson(Map<String, dynamic> json) => CfWorkerItem(
        scriptName: (json['scriptName'] ?? json['script_name'] ?? '').toString(),
        uuid: (json['uuid'] ?? '').toString(),
        proxyIp: (json['proxyIp'] ?? json['proxy_ip'] ?? '').toString(),
        customDomains: [
          for (final d in (json['customDomains'] ?? json['custom_domains'] ?? const []) as List)
            d.toString(),
        ],
        workersDevHost:
            (json['workersDevHost'] ?? json['workers_dev_host'] ?? '').toString(),
        modifiedOn: (json['modifiedOn'] ?? json['modified_on'] ?? '').toString(),
        templateVersion:
            (json['templateVersion'] ?? json['template_version'] ?? '').toString(),
        canAutoUpgrade: json['canAutoUpgrade'] == true,
      );
}

class SavedCfAccount {
  const SavedCfAccount({
    required this.accountId,
    required this.accountName,
    required this.apiToken,
    this.workersSubdomain = '',
    this.zones = const [],
    this.workers = const [],
  });

  final String accountId;
  final String accountName;
  final String apiToken;
  final String workersSubdomain;
  final List<CfZone> zones;
  final List<CfWorkerItem> workers;

  SavedCfAccount copyWith({
    String? accountName,
    String? apiToken,
    String? workersSubdomain,
    List<CfZone>? zones,
    List<CfWorkerItem>? workers,
  }) =>
      SavedCfAccount(
        accountId: accountId,
        accountName: accountName ?? this.accountName,
        apiToken: apiToken ?? this.apiToken,
        workersSubdomain: workersSubdomain ?? this.workersSubdomain,
        zones: zones ?? this.zones,
        workers: workers ?? this.workers,
      );

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'accountName': accountName,
        'apiToken': apiToken,
        'workersSubdomain': workersSubdomain,
        'zones': [for (final z in zones) z.toJson()],
        'workers': [for (final w in workers) w.toJson()],
      };

  factory SavedCfAccount.fromJson(Map<String, dynamic> json) => SavedCfAccount(
        accountId: (json['accountId'] ?? '').toString(),
        accountName: (json['accountName'] ?? '').toString(),
        apiToken: (json['apiToken'] ?? '').toString(),
        workersSubdomain: (json['workersSubdomain'] ?? '').toString(),
        zones: [
          for (final z in (json['zones'] as List?) ?? const [])
            if (z is Map<String, dynamic>) CfZone.fromJson(z),
        ],
        workers: [
          for (final w in (json['workers'] as List?) ?? const [])
            if (w is Map<String, dynamic>) CfWorkerItem.fromJson(w),
        ],
      );
}

class CfAccount {
  const CfAccount({
    required this.id,
    required this.name,
    required this.workersSubdomain,
    required this.zones,
  });

  final String id;
  final String name;
  final String workersSubdomain;
  final List<CfZone> zones;
}

class PreferEntry {
  const PreferEntry({
    required this.address,
    required this.port,
    required this.remark,
    this.isBuiltIn = false,
    this.remarkEn,
    this.cloudRttMs,
    this.cloudRegion,
    this.source,
    this.supportedPorts = const [443, 80],
  });

  final String address;
  final int port;
  final String remark;

  /// 内置/云端精选节点在界面上不直接暴露原始优选 IP/域名。
  final bool isBuiltIn;

  /// 可选英文别名（云端下发或内置双语用）。
  final String? remarkEn;

  /// 阿里云参考延迟（仅作参考，最终排序仍以手机端 3 秒本地精测为准）。
  final int? cloudRttMs;
  final String? cloudRegion;
  final String? source;

  /// 扫描器实测返回 200 OK 的端口列表（如 [443, 80] 或 [443]）。
  final List<int> supportedPorts;

  Map<String, dynamic> toJson() => {
        'address': address,
        'port': port,
        'remark': remark,
        'isBuiltIn': isBuiltIn,
        'ports': supportedPorts,
        if (remarkEn != null) 'remarkEn': remarkEn,
        if (cloudRttMs != null) 'cloudRttMs': cloudRttMs,
        if (cloudRegion != null) 'cloudRegion': cloudRegion,
        if (source != null) 'source': source,
      };

  factory PreferEntry.fromJson(Map<String, dynamic> json) {
    final port = (json['port'] as num?)?.toInt() ?? 443;
    final rawPorts = json['ports'];
    final parsedPorts = rawPorts is List
        ? rawPorts
            .whereType<num>()
            .map((e) => e.toInt())
            .where((p) => p > 0 && p <= 65535)
            .toList()
        : <int>[];
    return PreferEntry(
      address: (json['address'] ?? json['host'] ?? '').toString(),
      port: port,
      remark: (json['remark'] ?? json['alias'] ?? '').toString(),
      isBuiltIn: json['isBuiltIn'] != false,
      remarkEn: (json['remarkEn'] ?? json['alias_en'])?.toString(),
      cloudRttMs: (json['cloudRttMs'] ?? json['rtt_ms']) is num
          ? ((json['cloudRttMs'] ?? json['rtt_ms']) as num).toInt()
          : null,
      cloudRegion: (json['cloudRegion'] ?? json['region'])?.toString(),
      source: json['source']?.toString(),
      supportedPorts: parsedPorts.isNotEmpty ? parsedPorts : [port],
    );
  }
}

class DeviceAuthSession {
  const DeviceAuthSession({
    required this.deviceCode,
    required this.userCode,
    required this.verificationUri,
    required this.expiresIn,
    this.interval = 5,
    this.scope = 'read:user',
    this.expiresAt,
  });

  final String deviceCode;
  final String userCode;
  final String verificationUri;
  final int expiresIn;
  final int interval;
  final String scope;
  final DateTime? expiresAt;
}

class CloudVerifyResult {
  const CloudVerifyResult({
    required this.ok,
    this.starred = false,
    this.pending = false,
    this.slowDown = false,
    this.expired = false,
    this.notStarred = false,
    this.sessionToken = '',
    this.updatedAt = '',
    this.nodes = const [],
    this.error = '',
    this.errorCode = '',
  });

  final bool ok;
  final bool starred;
  final bool pending;
  final bool slowDown;
  final bool expired;
  final bool notStarred;
  final String sessionToken;
  final String updatedAt;
  final List<PreferEntry> nodes;
  final String error;
  final String errorCode;
}

class ProxyNode {
  const ProxyNode({
    required this.name,
    required this.address,
    required this.port,
    required this.host,
    required this.useTls,
    required this.uri,
  });

  final String name;
  final String address;
  final int port;
  final String host;
  final bool useTls;
  final String uri;

  String get key => '$address:$port';
}

class DeployResult {
  const DeployResult({
    required this.host,
    required this.uuid,
    required this.useTls,
    required this.nodes,
    required this.vlessAll,
    required this.clashYaml,
  });

  final String host;
  final String uuid;
  final bool useTls;
  final List<ProxyNode> nodes;
  final String vlessAll;
  final String clashYaml;
}

class HealthResult {
  const HealthResult({
    required this.ok,
    required this.statusCode,
    required this.diagnosis,
    this.via = '',
    this.latencyMs,
  });

  final bool ok;
  final int statusCode;
  final String diagnosis;
  final String via;
  final int? latencyMs;
}

class SpeedResult {
  const SpeedResult({
    required this.address,
    required this.port,
    required this.remark,
    required this.ip,
    required this.ok,
    required this.detail,
    this.latencyMs,
  });

  final String address;
  final int port;
  final String remark;
  final String ip;
  final bool ok;
  final String detail;
  final int? latencyMs;

  String get key => '$address:$port';
}
