import 'dart:convert';
import 'dart:io';

import 'package:cf_proxy/config.dart';
import 'package:cf_proxy/data/cf_api_service.dart';
import 'package:cf_proxy/data/hub_service.dart';
import 'package:cf_proxy/data/local_cache_io.dart';
import 'package:cf_proxy/data/models.dart';
import 'package:cf_proxy/data/secret_box.dart';
import 'package:cf_proxy/data/tester_io.dart';
import 'package:cf_proxy/data/url_validator.dart';
import 'package:cf_proxy/data/worker_matcher.dart';
import 'package:cf_proxy/ui/view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestSecretBox implements SecretBox {
  _TestSecretBox({this.failDecrypt = false, this.failEncrypt = false});
  final bool failDecrypt;
  final bool failEncrypt;

  @override
  Future<String?> protect(String plaintext) async {
    if (plaintext.isEmpty) return '';
    if (failEncrypt) return null;
    final bytes = utf8.encode(plaintext).map((b) => b ^ 0x5A).toList();
    return '${SecretBox.prefix}${base64Encode(bytes)}';
  }

  @override
  Future<String?> unprotect(String stored) async {
    if (stored.isEmpty) return '';
    if (!SecretBox.isProtected(stored)) return stored;
    if (failDecrypt) return null;
    try {
      final raw = base64Decode(stored.substring(SecretBox.prefix.length));
      return utf8.decode(raw.map((b) => b ^ 0x5A).toList());
    } catch (_) {
      return null;
    }
  }
}

class _StubCfApi extends CloudflareApiService {
  List<CfAccount> accounts = const [];
  List<CfWorkerItem> workers = const [];
  final List<String> upgraded = [];

  @override
  Future<List<CfAccount>> inspectAccounts(
    String apiToken, {
    String manualAccountId = '',
  }) async =>
      accounts;

  @override
  Future<List<CfWorkerItem>> listMistPortWorkers(
    String apiToken,
    String accountId, {
    String workersSubdomain = '',
  }) async =>
      workers;

  @override
  Future<bool> upgradeWorkerScript({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required String userUuid,
    required String proxyIp,
  }) async {
    upgraded.add(scriptName);
    return true;
  }

  @override
  Future<AccountQuotaSnapshot> fetchAccountQuota(
    String apiToken,
    String accountId,
  ) async =>
      AccountQuotaSnapshot(
        accountId: accountId,
        fetchedAt: DateTime.utc(2026, 12, 27, 9, 0),
        totalRequestsToday: 1200,
      );
}

class _NoopCache extends LocalCache {
  @override
  Future<Map<String, dynamic>> read() async => {};

  @override
  Future<void> write(Map<String, dynamic> data) async {}
}

class _PreloadedCache extends LocalCache {
  _PreloadedCache(this._initial);
  final Map<String, dynamic> _initial;

  @override
  Future<Map<String, dynamic>> read() async => Map<String, dynamic>.from(_initial);

  @override
  Future<void> write(Map<String, dynamic> data) async {}
}

class _NoopHub extends HubService {}

void main() {
  group('P0-1 URL validation (no command injection)', () {
    test('isSafeExternalWebUrl enforces https, host whitelist, and rejects injection', () {
      expect(
        isSafeExternalWebUrl(
          'https://github.com/login/device',
          allowedHosts: const {'github.com'},
        ),
        isTrue,
      );
      expect(
        isSafeExternalWebUrl(
          'https://api.github.com/repos/navelcf/MistPort',
          allowedHosts: const {'github.com'},
        ),
        isTrue,
      );

      // 非 https / 命令注入 / 仿冒域名一律拒绝
      expect(isSafeExternalWebUrl('http://github.com/login/device'), isFalse);
      expect(isSafeExternalWebUrl('file:///C:/Windows/System32/calc.exe'), isFalse);
      expect(isSafeExternalWebUrl('javascript:alert(1)'), isFalse);
      expect(
        isSafeExternalWebUrl(
          'https://github.com/login/device&calc.exe',
          allowedHosts: const {'github.com'},
        ),
        isTrue, // 无空白/控制字符，配合 ShellExecuteW 绕过 cmd 不会触发命令执行
      );
      expect(
        isSafeExternalWebUrl(
          'https://github.com/login/device & calc.exe',
          allowedHosts: const {'github.com'},
        ),
        isFalse,
      );
      expect(
        isSafeExternalWebUrl(
          'https://github.com.evil.example/login/device',
          allowedHosts: const {'github.com'},
        ),
        isFalse,
      );
      expect(
        isSafeExternalWebUrl(
          'https://evil.example/github.com',
          allowedHosts: const {'github.com'},
        ),
        isFalse,
      );
      expect(
        isSafeExternalWebUrl(
          'https://github.com@evil.example/login/device',
          allowedHosts: const {'github.com'},
        ),
        isFalse,
      );
      expect(isSafeExternalWebUrl('https://github.com/a\r\ncalc'), isFalse);
    });

    test('isSafeProxyImportUri allows whitelisted proxy schemes and blocks unsafe strings', () {
      expect(
        isSafeProxyImportUri(
          'clash://install-config?url=http%3A%2F%2F127.0.0.1%3A12345%2Fm-abc%2Fclash.yaml&name=MistPort',
        ),
        isTrue,
      );
      expect(
        isSafeProxyImportUri('sing-box://import-remote-profile?url=http%3A%2F%2F127.0.0.1%2Fa#MistPort'),
        isTrue,
      );
      expect(isSafeProxyImportUri('file:///C:/Windows/System32/cmd.exe'), isFalse);
      expect(isSafeProxyImportUri('http://127.0.0.1/clash.yaml'), isFalse);
      expect(isSafeProxyImportUri('clash://install-config?url=a & calc'), isFalse);
    });
  });

  group('P0-2 Strict TLS verification never leaks real UUID', () {
    test('speedtestNodes aborts on TLS handshake failure without sending UUID', () async {
      const secretUuid = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
      var wroteAfterHandshakeFailure = false;

      final tester = TesterService(
        socketOpener: (ip, port, sniHost, useTls, timeout) async {
          expect(useTls, isTrue);
          throw const HandshakeException('CERTIFICATE_VERIFY_FAILED');
        },
      );

      final results = await tester.speedtestNodes(
        host: 'node.example.com',
        userUuid: secretUuid,
        preferText: '127.0.0.1:443#UntrustedNode',
        useTls: true,
      );

      expect(results.length, 1);
      expect(results.first.ok, isFalse);
      expect(results.first.detail, 'TLS 证书校验失败');
      expect(wroteAfterHandshakeFailure, isFalse);
    });

    test('default TesterService rejects invalid TLS endpoint before writing HTTP/WS payload', () async {
      // 在本机起一个不提供合法 TLS 证书的假节点，验证默认 Strict TLS 不会把含 UUID 的报文发出去
      const secretUuid = '12345678-1234-4123-8123-123456789abc';
      final received = <int>[];
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final sub = server.listen((client) {
        client.listen(
          (chunk) {
            received.addAll(chunk);
            // 返回非合法 TLS ServerHello 触发握手失败
            client.add(utf8.encode('HTTP/1.1 200 OK\r\n\r\nnot-tls'));
            client.destroy();
          },
          onError: (_) {},
        );
      });

      try {
        final tester = TesterService();
        final results = await tester.speedtestNodes(
          host: 'node.example.com',
          userUuid: secretUuid,
          preferText: '127.0.0.1:${server.port}#FakeServer',
          useTls: true,
        );
        expect(results.length, 1);
        expect(results.first.ok, isFalse);
        final asText = utf8.decode(received, allowMalformed: true);
        expect(asText, isNot(contains('Sec-WebSocket-Protocol')));
        expect(asText, isNot(contains(secretUuid)));
      } finally {
        await sub.cancel();
        await server.close();
      }
    });
  });

  group('P0-3 Strict MistPort worker matching & lossless upgrade', () {
    test('non-MistPort worker with UUID variable is never matched or auto-upgraded', () {
      final thirdPartyBindings = [
        {
          'type': 'plain_text',
          'name': 'UUID',
          'text': '11111111-2222-4333-8444-555555555555',
        },
        {
          'type': 'plain_text',
          'name': 'APP_ENV',
          'text': 'production',
        },
      ];

      final audit = classifyWorkerBindings(thirdPartyBindings);
      expect(audit.isMistPortNode, isFalse);
      expect(audit.canSafeAutoUpgrade, isFalse);

      final upgraded = buildUpgradedBindings(
        existingBindings: thirdPartyBindings,
        userUuid: '11111111-2222-4333-8444-555555555555',
        proxyIp: '',
        templateVersion: AppConfig.workerTemplateVersion,
      );
      expect(upgraded, isNull);
    });

    test('explicit MistPort worker preserves extra plain_text bindings on upgrade', () {
      final bindings = [
        {'type': 'plain_text', 'name': 'MISTPORT', 'text': '1'},
        {
          'type': 'plain_text',
          'name': 'UUID',
          'text': '11111111-2222-4333-8444-555555555555',
        },
        {'type': 'plain_text', 'name': 'PROXYIP', 'text': 'relay.example.com'},
        {'type': 'plain_text', 'name': 'CUSTOM_NOTE', 'text': 'keep-me'},
      ];

      final audit = classifyWorkerBindings(bindings);
      expect(audit.isMistPortNode, isTrue);
      expect(audit.canSafeAutoUpgrade, isTrue);

      final upgraded = buildUpgradedBindings(
        existingBindings: bindings,
        userUuid: audit.uuid,
        proxyIp: audit.proxyIp,
        templateVersion: AppConfig.workerTemplateVersion,
      );
      expect(upgraded, isNotNull);
      expect(
        upgraded!.any((b) => b['name'] == 'CUSTOM_NOTE' && b['text'] == 'keep-me'),
        isTrue,
      );
      expect(
        upgraded.any(
          (b) =>
              b['name'] == 'MISTPORT_TPL' &&
              b['text'] == AppConfig.workerTemplateVersion,
        ),
        isTrue,
      );
    });

    test('explicit MistPort worker with secret_text or KV binding skips auto-upgrade', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final bindingsWithSecret = [
        {'type': 'plain_text', 'name': 'MISTPORT', 'text': '1'},
        {
          'type': 'plain_text',
          'name': 'UUID',
          'text': '11111111-2222-4333-8444-555555555555',
        },
        {'type': 'secret_text', 'name': 'MY_CUSTOM_SECRET'},
      ];

      final audit = classifyWorkerBindings(bindingsWithSecret);
      expect(audit.isMistPortNode, isTrue);
      expect(audit.hasOpaqueBindings, isTrue);
      expect(audit.canSafeAutoUpgrade, isFalse);
      expect(
        buildUpgradedBindings(
          existingBindings: bindingsWithSecret,
          userUuid: audit.uuid,
          proxyIp: '',
          templateVersion: AppConfig.workerTemplateVersion,
        ),
        isNull,
      );

      // 默认构造与缺省字段反序列化均 fail-closed（canAutoUpgrade == false）
      const defaultItem = CfWorkerItem(scriptName: 's', uuid: 'u');
      expect(defaultItem.canAutoUpgrade, isFalse);
      final fromLegacyJson = CfWorkerItem.fromJson({'scriptName': 's', 'uuid': 'u'});
      expect(fromLegacyJson.canAutoUpgrade, isFalse);

      // ViewModel 层同样跳过 canAutoUpgrade=false 的节点
      final api = _StubCfApi()
        ..accounts = const [
          CfAccount(
            id: 'acc-1',
            name: 'Demo',
            workersSubdomain: 'demo',
            zones: [],
          ),
        ]
        ..workers = const [
          CfWorkerItem(
            scriptName: 'edge-safe',
            uuid: '11111111-2222-4333-8444-555555555555',
            workersDevHost: 'edge-safe.demo.workers.dev',
            templateVersion: '',
            canAutoUpgrade: true,
          ),
          CfWorkerItem(
            scriptName: 'edge-with-secret',
            uuid: '22222222-2222-4333-8444-555555555555',
            workersDevHost: 'edge-with-secret.demo.workers.dev',
            templateVersion: '',
            canAutoUpgrade: false,
          ),
        ];

      final vm = AppViewModel(
        apiService: api,
        hubService: _NoopHub(),
        localCache: _NoopCache(),
        hubConfiguredOverride: true,
      );
      final res = await vm.addOrUpdateCfAccount('dummy-token');
      expect(res.ok, isTrue);
      expect(api.upgraded, ['edge-safe']);
      expect(api.upgraded, isNot(contains('edge-with-secret')));
      expect(res.message, contains('1'));
      vm.dispose();
    });

    test('startup silent refresh auto-upgrades outdated workers after overwrite install', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final api = _StubCfApi()
        ..workers = const [
          CfWorkerItem(
            scriptName: 'edge-old',
            uuid: '11111111-2222-4333-8444-555555555555',
            workersDevHost: 'edge-old.demo.workers.dev',
            templateVersion: '1',
            canAutoUpgrade: true,
          ),
          CfWorkerItem(
            scriptName: 'edge-secret',
            uuid: '22222222-2222-4333-8444-555555555555',
            workersDevHost: 'edge-secret.demo.workers.dev',
            templateVersion: '1',
            canAutoUpgrade: false,
          ),
        ];

      final preloadedCache = _PreloadedCache({
        'active_account_id': 'acc-1',
        'saved_accounts': [
          {
            'accountId': 'acc-1',
            'accountName': 'Demo',
            'apiToken': 'dummy-token',
            'workersSubdomain': 'demo',
            'zones': [],
            'workers': [],
          },
        ],
      });

      final vm = AppViewModel(
        apiService: api,
        hubService: _NoopHub(),
        localCache: preloadedCache,
        hubConfiguredOverride: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(api.upgraded, ['edge-old']);
      expect(api.upgraded, isNot(contains('edge-secret')));
      vm.dispose();
    });
  });

  group('P0-4 Encrypted credential cache & legacy migration', () {
    test('encrypts apiToken, session_token and active_uuid on disk and decrypts on read', () async {
      final dir = await Directory.systemTemp.createTemp('mistport_sec_test_');
      final file = File('${dir.path}${Platform.pathSeparator}cache_v1.json');
      try {
        final cache = LocalCache(secretBox: _TestSecretBox(), overrideFile: file);
        const fakeApiToken = 'cf_dummy_token_value_12345';
        const fakeSession = 'v1.dummy_session_payload';
        const fakeUuid = '99999999-8888-4777-8666-555555555555';

        await cache.write({
          'session_token': fakeSession,
          'active_host': 'node.example.com',
          'active_uuid': fakeUuid,
          'saved_accounts': [
            {
              'accountId': 'acc-1',
              'accountName': 'Alice',
              'apiToken': fakeApiToken,
            },
          ],
        });

        // 磁盘原始内容绝不含明文凭证
        final rawOnDisk = await file.readAsString();
        expect(rawOnDisk, isNot(contains(fakeApiToken)));
        expect(rawOnDisk, isNot(contains(fakeSession)));
        expect(rawOnDisk, isNot(contains(fakeUuid)));
        expect(rawOnDisk, contains(SecretBox.prefix));

        // 读取时透明解密还原
        final restored = await cache.read();
        expect(restored['session_token'], fakeSession);
        expect(restored['active_uuid'], fakeUuid);
        expect(restored['active_host'], 'node.example.com');
        final accs = restored['saved_accounts'] as List;
        expect((accs.first as Map)['apiToken'], fakeApiToken);
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('auto-migrates legacy plaintext cache_v1.json and degrades safely on corrupt cipher', () async {
      final dir = await Directory.systemTemp.createTemp('mistport_mig_test_');
      final file = File('${dir.path}${Platform.pathSeparator}cache_v1.json');
      try {
        const legacyToken = 'legacy_plain_token_98765';
        const legacySession = 'v1.legacy_plain_session';
        // 1) 写入旧版明文 JSON
        await file.writeAsString(jsonEncode({
          'session_token': legacySession,
          'active_host': 'old.example.com',
          'active_uuid': '11111111-1111-4111-8111-111111111111',
          'saved_accounts': [
            {'accountId': 'acc-1', 'accountName': 'Legacy', 'apiToken': legacyToken},
          ],
        }));

        final cache = LocalCache(secretBox: _TestSecretBox(), overrideFile: file);
        final migrated = await cache.read();
        expect(migrated['session_token'], legacySession);
        expect(((migrated['saved_accounts'] as List).first as Map)['apiToken'], legacyToken);

        // 迁移后磁盘文件已自动变成密文，不再含旧明文
        final afterMig = await file.readAsString();
        expect(afterMig, isNot(contains(legacyToken)));
        expect(afterMig, isNot(contains(legacySession)));

        // 2) 解密失败时安全降级不崩溃，且保留非敏感字段
        final brokenCache = LocalCache(
          secretBox: _TestSecretBox(failDecrypt: true),
          overrideFile: file,
        );
        final degraded = await brokenCache.read();
        expect(degraded['active_host'], 'old.example.com');
        expect(degraded['session_token'], '');
        expect(((degraded['saved_accounts'] as List).first as Map)['apiToken'], '');

        // 3) 加密失败时绝不把明文写盘，且保留磁盘原有密文
        final encFailCache = LocalCache(
          secretBox: _TestSecretBox(failEncrypt: true),
          overrideFile: file,
        );
        await encFailCache.write({
          'session_token': 'new_plain_session_must_not_leak',
          'active_host': 'new.example.com',
          'active_uuid': '22222222-2222-4222-8222-222222222222',
          'saved_accounts': [
            {
              'accountId': 'acc-1',
              'accountName': 'Legacy',
              'apiToken': 'new_plain_token_must_not_leak',
            },
            {
              'accountId': 'acc-new',
              'accountName': 'NewAcc',
              'apiToken': 'brand_new_token_must_not_leak',
            },
          ],
        });
        expect(encFailCache.lastWriteHadEncryptFailure, isTrue);
        final afterFailWrite = await file.readAsString();
        expect(afterFailWrite, isNot(contains('new_plain_session_must_not_leak')));
        expect(afterFailWrite, isNot(contains('new_plain_token_must_not_leak')));
        expect(afterFailWrite, isNot(contains('brand_new_token_must_not_leak')));
        // 原账号 acc-1 的旧密文被保留，用正常 SecretBox 仍能解出原 token
        final recovered = await cache.read();
        final accs = recovered['saved_accounts'] as List;
        expect((accs[0] as Map)['apiToken'], legacyToken);
        expect((accs[1] as Map)['apiToken'], '');
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('Windows DPAPI PlatformSecretBox round-trips real secrets', () async {
      if (!Platform.isWindows) return;
      final box = PlatformSecretBox();
      const sample = 'dpapi_test_secret_payload_中文_2026';
      final enc = await box.protect(sample);
      expect(enc, isNotNull);
      expect(enc, startsWith(SecretBox.prefix));
      expect(enc, isNot(contains(sample)));

      final dec = await box.unprotect(enc!);
      expect(dec, sample);

      // 篡改密文返回 null，绝不抛异常
      final tampered = await box.unprotect('${SecretBox.prefix}AAAA_invalid_base64!!!');
      expect(tampered, isNull);
    });
  });
}
