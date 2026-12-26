import 'dart:convert';
import 'dart:math';

import 'models.dart';

/// 唯一内置默认起步优选节点（无需 Star，开箱即用；其余多地区优选与冷门节点均由云端校验 Star 后动态下发）。
const starterPreferLines = [
  'cf.090227.xyz#公益优选-默认',
];

String generateUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

List<PreferEntry> parsePreferEntries(
  String rawText, {
  required int defaultPort,
  bool isBuiltIn = false,
}) {
  final entries = <PreferEntry>[];
  for (final rawLine in rawText.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;

    String addrPart;
    String remark;
    final hashIdx = line.indexOf('#');
    if (hashIdx != -1) {
      addrPart = line.substring(0, hashIdx).trim();
      remark = line.substring(hashIdx + 1).trim();
    } else {
      addrPart = line;
      remark = '';
    }

    var address = addrPart;
    var port = defaultPort;

    if (addrPart.startsWith('[')) {
      final end = addrPart.indexOf(']');
      if (end != -1) {
        address = addrPart.substring(0, end + 1);
        final rest = addrPart.substring(end + 1);
        if (rest.startsWith(':')) {
          final parsed = int.tryParse(rest.substring(1));
          if (parsed != null && parsed > 0 && parsed <= 65535) port = parsed;
        }
      }
    } else if (addrPart.contains(':')) {
      final idx = addrPart.lastIndexOf(':');
      final parsed = int.tryParse(addrPart.substring(idx + 1));
      if (parsed != null && parsed > 0 && parsed <= 65535) {
        address = addrPart.substring(0, idx).trim();
        port = parsed;
      }
    }

    if (address.isEmpty) continue;
    entries.add(
      PreferEntry(
        address: address,
        port: port,
        remark: remark.isEmpty ? address : remark,
        isBuiltIn: isBuiltIn,
      ),
    );
  }
  return entries;
}

String serializePreferEntries(List<PreferEntry> entries, {required int defaultPort}) {
  return entries.map((e) {
    final addr = e.port == defaultPort ? e.address : '${e.address}:${e.port}';
    return '$addr#${e.remark}';
  }).join('\n');
}

String buildVlessUri({
  required String userUuid,
  required String address,
  required int port,
  required String host,
  required bool useTls,
  required String remark,
}) {
  final params = <String, String>{
    'encryption': 'none',
    'type': 'ws',
    'host': host,
    'path': '/?ed=2048',
    if (useTls) ...{
      'security': 'tls',
      'sni': host,
      'fp': 'randomized',
    } else
      'security': 'none',
  };
  final query = Uri(queryParameters: params).query;
  final fragment = Uri.encodeComponent(remark);
  return 'vless://$userUuid@$address:$port?$query#$fragment';
}

DeployResult generateNodes({
  required String host,
  required String userUuid,
  required String preferText,
  required bool useTls,
}) {
  final defaultPort = useTls ? 443 : 80;
  var entries = parsePreferEntries(preferText, defaultPort: defaultPort);
  if (entries.isEmpty) {
    entries = [PreferEntry(address: host, port: defaultPort, remark: '直连默认')];
  }
  return generateNodesFromEntries(
    host: host,
    userUuid: userUuid,
    entries: entries,
    useTls: useTls,
  );
}

DeployResult generateNodesFromEntries({
  required String host,
  required String userUuid,
  required List<PreferEntry> entries,
  required bool useTls,
}) {
  final defaultPort = useTls ? 443 : 80;
  final effective = entries.isEmpty
      ? [PreferEntry(address: host, port: defaultPort, remark: '直连默认')]
      : entries;

  final nodes = <ProxyNode>[];
  final usedNames = <String>{};

  for (var i = 0; i < effective.length; i++) {
    final entry = effective[i];
    final suffix = useTls ? 'TLS' : 'HTTP80';
    final baseName = 'MP-${entry.remark}-$suffix';
    final name = usedNames.contains(baseName) ? '$baseName-${i + 1}' : baseName;
    usedNames.add(name);

    final uri = buildVlessUri(
      userUuid: userUuid,
      address: entry.address,
      port: entry.port,
      host: host,
      useTls: useTls,
      remark: name,
    );
    nodes.add(
      ProxyNode(
        name: name,
        address: entry.address,
        port: entry.port,
        host: host,
        useTls: useTls,
        uri: uri,
      ),
    );
  }

  final vlessAll = nodes.map((n) => n.uri).join('\n');
  final clashYaml = buildClashYaml(nodes, userUuid: userUuid);

  return DeployResult(
    host: host,
    uuid: userUuid,
    useTls: useTls,
    nodes: nodes,
    vlessAll: vlessAll,
    clashYaml: clashYaml,
  );
}

const _wsBrowserUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
    'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

String buildClashYaml(List<ProxyNode> nodes, {required String userUuid}) {
  final lines = <String>[
    'dns:',
    '  enable: true',
    '  ipv6: false',
    '  enhanced-mode: fake-ip',
    '  fake-ip-range: 198.18.0.1/16',
    '  default-nameserver:',
    '    - 223.5.5.5',
    '    - 119.29.29.29',
    '  nameserver:',
    '    - https://dns.alidns.com/dns-query',
    '    - https://doh.pub/dns-query',
    '  fallback:',
    '    - https://1.1.1.1/dns-query',
    '    - https://dns.google/dns-query',
    '',
    'proxies:',
  ];
  for (final n in nodes) {
    final server = n.address.replaceAll('[', '').replaceAll(']', '');
    lines.addAll([
      '  - name: "${n.name}"',
      '    type: vless',
      '    server: "$server"',
      '    port: ${n.port}',
      '    uuid: "$userUuid"',
      '    udp: false',
      '    tls: ${n.useTls ? 'true' : 'false'}',
      '    network: ws',
    ]);
    if (n.useTls) {
      lines.addAll([
        '    servername: "${n.host}"',
        '    client-fingerprint: "chrome"',
      ]);
    }
    lines.addAll([
      '    ws-opts:',
      '      path: "/"',
      '      max-early-data: 2048',
      '      early-data-header-name: "Sec-WebSocket-Protocol"',
      '      headers:',
      '        Host: "${n.host}"',
      '        User-Agent: "$_wsBrowserUserAgent"',
    ]);
  }

  lines.addAll([
    '',
    'proxy-groups:',
    '  - name: "MistPort 优选节点"',
    '    type: select',
    '    proxies:',
    for (final n in nodes) '      - "${n.name}"',
    '',
    'rules:',
    '  - AND,((NETWORK,UDP),(DST-PORT,443)),REJECT',
    '  - MATCH,MistPort 优选节点',
  ]);
  return lines.join('\n');
}

/// sing-box 官方客户端（SFA 等）远程配置：VLESS + WebSocket（+TLS）。
/// 只给「一键导入客户端」里的 sing-box 格子用；不复制、不落盘。
String buildSingBoxJson(List<ProxyNode> nodes, {required String userUuid}) {
  final tags = [for (var i = 0; i < nodes.length; i++) 'node-${i + 1}'];
  final outbounds = <Map<String, dynamic>>[
    {
      'type': 'selector',
      'tag': 'proxy',
      'outbounds': ['auto', ...tags],
      'default': 'auto',
    },
    {
      'type': 'urltest',
      'tag': 'auto',
      'outbounds': tags,
      'url': 'https://www.gstatic.com/generate_204',
      'interval': '10m',
    },
    for (var i = 0; i < nodes.length; i++)
      {
        'type': 'vless',
        'tag': tags[i],
        'server': nodes[i].address.replaceAll('[', '').replaceAll(']', ''),
        'server_port': nodes[i].port,
        'uuid': userUuid,
        if (nodes[i].useTls)
          'tls': {
            'enabled': true,
            'server_name': nodes[i].host,
            'utls': {'enabled': true, 'fingerprint': 'chrome'},
          },
        'transport': {
          'type': 'ws',
          'path': '/?ed=2048',
          'headers': {
            'Host': nodes[i].host,
            'User-Agent': _wsBrowserUserAgent,
          },
        },
      },
    {'type': 'direct', 'tag': 'direct'},
  ];

  final config = <String, dynamic>{
    'log': {'level': 'info'},
    'inbounds': [
      {
        'type': 'tun',
        'tag': 'tun-in',
        'inet4_address': '172.19.0.1/30',
        'auto_route': true,
        'strict_route': true,
        'stack': 'system',
      },
    ],
    'outbounds': outbounds,
    'route': {
      'auto_detect_interface': true,
      'final': 'proxy',
      'rules': [
        {'action': 'sniff'},
        {'protocol': 'dns', 'action': 'hijack-dns'},
        {'network': 'udp', 'port': 443, 'action': 'reject'},
        {'ip_is_private': true, 'outbound': 'direct'},
      ],
    },
  };
  return const JsonEncoder.withIndent('  ').convert(config);
}
