import 'dart:convert';
import 'dart:io';

import 'package:cf_proxy/data/proxy_import_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LocalConfigServer serves GET and HEAD with Content-Length and Connection: close', () async {
    final server = LocalConfigServer();
    const yaml = 'proxies:\n  - name: "MistPort"\n';
    final base = await server.serve({'clash.yaml': yaml});
    expect(base, isNotNull);

    final client = HttpClient();
    try {
      // HEAD 探测
      final headReq = await client.headUrl(Uri.parse('${base}clash.yaml'));
      final headResp = await headReq.close();
      expect(headResp.statusCode, 200);
      expect(headResp.contentLength, utf8.encode(yaml).length);
      expect(headResp.headers.value(HttpHeaders.connectionHeader), 'close');
      await headResp.drain<void>();

      // GET 拉取完整内容
      final getReq = await client.getUrl(Uri.parse('${base}clash.yaml'));
      final getResp = await getReq.close();
      expect(getResp.statusCode, 200);
      expect(getResp.contentLength, utf8.encode(yaml).length);
      expect(getResp.headers.value(HttpHeaders.connectionHeader), 'close');
      final body = await getResp.transform(utf8.decoder).join();
      expect(body, yaml);

      // 非法路径返回 404
      final badReq = await client.getUrl(Uri.parse('${base}other.yaml'));
      final badResp = await badReq.close();
      expect(badResp.statusCode, 404);
      await badResp.drain<void>();
    } finally {
      client.close(force: true);
      server.stop();
    }
  });
}
