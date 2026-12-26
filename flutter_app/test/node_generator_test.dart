import 'package:cf_proxy/data/node_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generateNodes creates valid VLESS URIs and Clash YAML', () {
    final res = generateNodes(
      host: 'edge.example.com',
      userUuid: '77b710f4-813a-482f-8126-47fa6685da13',
      preferText: starterPreferLines.join('\n'),
      useTls: true,
    );

    expect(res.nodes.length, 1);
    expect(res.nodes.first.address, 'cf.090227.xyz');
    expect(res.nodes.first.port, 443);
    expect(
      res.nodes.first.uri,
      startsWith('vless://77b710f4-813a-482f-8126-47fa6685da13@cf.090227.xyz:443?'),
    );
    expect(res.clashYaml, contains('type: vless'));
    expect(res.clashYaml, contains('udp: false'));
    expect(res.clashYaml, contains('enhanced-mode: fake-ip'));
    expect(res.clashYaml, contains('AND,((NETWORK,UDP),(DST-PORT,443)),REJECT'));
    expect(res.clashYaml, contains('max-early-data: 2048'));
    expect(res.clashYaml, contains('User-Agent: "Mozilla/5.0'));
    expect(res.clashYaml, contains('MistPort 优选节点'));
    expect(res.clashYaml, isNot(contains('type: url-test')));
    final sbJson = buildSingBoxJson(
      res.nodes,
      userUuid: '77b710f4-813a-482f-8126-47fa6685da13',
    );
    expect(sbJson, contains('"User-Agent": "Mozilla/5.0'));
    expect(sbJson, contains('"port": 443'));
  });
}
