import 'package:cf_proxy/config.dart';
import 'package:cf_proxy/data/cf_api_service.dart';
import 'package:cf_proxy/data/hub_service.dart';
import 'package:cf_proxy/data/local_cache.dart';
import 'package:cf_proxy/data/models.dart';
import 'package:cf_proxy/data/release_checker.dart';
import 'package:cf_proxy/ui/view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryCache extends LocalCache {
  Map<String, dynamic> store = {};

  @override
  Future<Map<String, dynamic>> read() async => Map<String, dynamic>.from(store);

  @override
  Future<void> write(Map<String, dynamic> data) async {
    store = Map<String, dynamic>.from(data);
  }
}

class _FakeHubService extends HubService {
  DeviceAuthSession? nextDevice;
  CloudVerifyResult? nextVerify;
  CloudVerifyResult? nextPresets;
  int verifyCalls = 0;
  bool? lastManualFlag;

  @override
  Future<DeviceAuthSession> requestDeviceCode() async =>
      nextDevice ??
      DeviceAuthSession(
        deviceCode: 'dev-code',
        userCode: 'ABCD-1234',
        verificationUri: 'https://github.com/login/device',
        expiresIn: 900,
        interval: 5,
        expiresAt: DateTime(2026, 12, 26, 8, 15),
      );

  @override
  Future<CloudVerifyResult> verifyStar({
    String deviceCode = '',
    String sessionToken = '',
    bool manual = false,
  }) async {
    verifyCalls += 1;
    lastManualFlag = manual;
    return nextVerify ?? const CloudVerifyResult(ok: false, error: 'unconfigured');
  }

  @override
  Future<CloudVerifyResult> fetchPresets(String sessionToken) async =>
      nextPresets ?? const CloudVerifyResult(ok: false, error: 'unconfigured');
}

class _FakeCfApi extends CloudflareApiService {
  Map<String, List<CfAccount>> accountsByToken = {};
  Map<String, List<CfWorkerItem>> workersByAcc = {};
  final List<String> deletedScripts = [];
  final List<String> upgradedScripts = [];

  @override
  Future<bool> upgradeWorkerScript({
    required String apiToken,
    required String accountId,
    required String scriptName,
    required String jsCode,
    required String userUuid,
    required String proxyIp,
  }) async {
    upgradedScripts.add('$accountId/$scriptName:$userUuid');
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
        totalRequestsToday: 4200,
      );

  @override
  Future<List<CfAccount>> inspectAccounts(
    String apiToken, {
    String manualAccountId = '',
  }) async =>
      accountsByToken[apiToken.trim()] ?? const [];

  @override
  Future<List<CfWorkerItem>> listMistPortWorkers(
    String apiToken,
    String accountId, {
    String workersSubdomain = '',
  }) async =>
      workersByAcc[accountId] ?? const [];

  @override
  Future<void> deleteWorker(
    String apiToken,
    String accountId,
    String scriptName,
  ) async {
    deletedScripts.add('$accountId/$scriptName');
    workersByAcc[accountId] = (workersByAcc[accountId] ?? const [])
        .where((w) => w.scriptName != scriptName)
        .toList();
  }
}

void main() {
  group('PreferEntry & Hub response parsing', () {
    test('PreferEntry.fromJson parses supportedPorts and falls back to port', () {
      final dual = PreferEntry.fromJson({
        'host': '104.16.1.1',
        'port': 443,
        'ports': [443, 80],
        'alias': '云端优选 #1',
        'source': 'cold',
      });
      expect(dual.supportedPorts, [443, 80]);

      final single = PreferEntry.fromJson({
        'host': '104.16.1.2',
        'port': 443,
        'ports': [443],
        'alias': '云端优选 #2',
        'source': 'cold',
      });
      expect(single.supportedPorts, [443]);

      final fallback = PreferEntry.fromJson({
        'host': '104.16.1.3',
        'port': 80,
        'alias': '旧数据',
      });
      expect(fallback.supportedPorts, [80]);
    });

    test('HubService.parseVerifyResponse distinguishes 403, 401, 429 and 502', () {
      final hub = HubService();

      final notStarred = hub.parseVerifyResponse({
        'ok': false,
        'starred': false,
        'not_starred': true,
        'session_token': 'v1.reissued.token',
        '_http_status': 403,
      });
      expect(notStarred.notStarred, isTrue);
      expect(notStarred.expired, isFalse);
      expect(notStarred.sessionToken, 'v1.reissued.token');

      final expired = hub.parseVerifyResponse({
        'ok': false,
        'expired': true,
        '_http_status': 401,
      });
      expect(expired.expired, isTrue);
      expect(expired.notStarred, isFalse);

      final serverErr = hub.parseVerifyResponse({
        'ok': false,
        'error': 'GitHub API HTTP 502',
        '_http_status': 502,
      });
      expect(serverErr.ok, isFalse);
      expect(serverErr.expired, isFalse);
      expect(serverErr.notStarred, isFalse);

      final rateLimited = hub.parseVerifyResponse({
        'ok': false,
        'pending': false,
        'slow_down': true,
        'error_code': 'rate_limited',
        '_http_status': 429,
      });
      expect(rateLimited.slowDown, isTrue);
      expect(rateLimited.pending, isFalse);
      expect(rateLimited.errorCode, 'rate_limited');
    });
  });

  group('AppViewModel cloud hub behavior', () {
    test('Port filtering never injects 443-only cloud nodes into non-TLS 80 mode', () async {
      final hub = _FakeHubService();
      final cache = _MemoryCache();
      final vm = AppViewModel(
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
      );
      vm.activeUseTls = false; // 80 HTTP mode
      vm.starUnlocked = true;
      vm.hubSessionToken = 'v1.sess.1';

      hub.nextPresets = const CloudVerifyResult(
        ok: true,
        starred: true,
        sessionToken: 'v1.sess.1',
        updatedAt: '2026-12-26T00:00:00Z',
        nodes: [
          PreferEntry(
            address: '104.16.2.1',
            port: 443,
            remark: '仅443节点',
            isBuiltIn: true,
            source: 'cold',
            supportedPorts: [443],
          ),
        ],
      );

      final (count, fromCloud, note) = await vm.refreshCloudRoutes();
      expect(count, 0);
      expect(fromCloud, isTrue);
      expect(note, isNotNull);
      expect(vm.preferEntries.any((e) => e.address == '104.16.2.1'), isFalse);

      hub.nextPresets = const CloudVerifyResult(
        ok: true,
        starred: true,
        sessionToken: 'v1.sess.2',
        updatedAt: '2026-12-26T00:05:00Z',
        nodes: [
          PreferEntry(
            address: '104.16.2.1',
            port: 443,
            remark: '仅443节点',
            isBuiltIn: true,
            source: 'cold',
            supportedPorts: [443],
          ),
          PreferEntry(
            address: '104.16.2.2',
            port: 443,
            remark: '双端口节点',
            isBuiltIn: true,
            source: 'cold',
            supportedPorts: [443, 80],
          ),
        ],
      );

      final (count2, _, note2) = await vm.refreshCloudRoutes();
      expect(count2, 1);
      expect(note2, isNull);
      // 滑动重签的新 session_token 必须同步覆盖并写入缓存
      expect(vm.hubSessionToken, 'v1.sess.2');
      expect(cache.store['session_token'], 'v1.sess.2');
      final added = vm.preferEntries.firstWhere((e) => e.address == '104.16.2.2');
      expect(added.port, 80);
      expect(vm.preferEntries.any((e) => e.address == '104.16.2.1'), isFalse);
      vm.dispose();
    });

    test('refreshCloudRoutes preserves starUnlocked on 502, keeps session on 403, clears on 401', () async {
      final hub = _FakeHubService();
      final cache = _MemoryCache();
      final vm = AppViewModel(
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
      );
      vm.activeUseTls = true;
      vm.starUnlocked = true;
      vm.hubSessionToken = 'v1.sess.ok';
      vm.cachedCloudNodes = const [
        PreferEntry(
          address: '104.16.9.9',
          port: 443,
          remark: '缓存节点',
          isBuiltIn: true,
          source: 'cold',
          supportedPorts: [443, 80],
        ),
      ];

      // 502 错误：不撤销解锁，保留缓存
      hub.nextPresets = const CloudVerifyResult(
        ok: false,
        error: 'GitHub API HTTP 502',
      );
      final (c502, fromCloud502, note502) = await vm.refreshCloudRoutes();
      expect(vm.starUnlocked, isTrue);
      expect(fromCloud502, isFalse);
      expect(c502, 1);
      expect(note502, isNotNull);

      // 403 notStarred：锁定云端池，但保留 Worker 重签的新 session_token（点回 Star 免重授权）
      hub.nextPresets = const CloudVerifyResult(
        ok: false,
        starred: false,
        notStarred: true,
        sessionToken: 'v1.sess.unstarred',
      );
      await vm.refreshCloudRoutes();
      expect(vm.starUnlocked, isFalse);
      expect(vm.hubSessionToken, 'v1.sess.unstarred');
      expect(cache.store['session_token'], 'v1.sess.unstarred');

      // 401 expired：清空 session 并撤销解锁
      vm.starUnlocked = true;
      hub.nextPresets = const CloudVerifyResult(ok: false, expired: true);
      await vm.refreshCloudRoutes();
      expect(vm.starUnlocked, isFalse);
      expect(vm.hubSessionToken, isEmpty);
      vm.dispose();
    });

    test('Polling stops at deviceAuth.expiresAt even after session_token is acquired, and manual respects expired code', () async {
      var now = DateTime(2026, 12, 26, 8, 0, 0);
      final hub = _FakeHubService()
        ..nextDevice = DeviceAuthSession(
          deviceCode: 'dev-code',
          userCode: 'ABCD-1234',
          verificationUri: 'https://github.com/login/device',
          expiresIn: 900,
          interval: 5,
          expiresAt: DateTime(2026, 12, 26, 8, 15, 0),
        );
      final cache = _MemoryCache();
      final vm = AppViewModel(
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
        clock: () => now,
      );

      // 1) 未换到 session 时若已过 expiresAt，手动验证同样直接拦截不发请求
      await vm.startGitHubDeviceAuth();
      now = DateTime(2026, 12, 26, 8, 16, 0);
      final manualExpired = await vm.verifyStarWithHub(fromPolling: false);
      expect(manualExpired, isFalse);
      expect(hub.verifyCalls, 0);
      expect(vm.deviceAuth, isNull);
      expect(vm.starAuthMessage, isNotNull);

      // 2) 重新取码后拿到 session_token 但一直不点 Star：超过 15 分钟截止线，轮询自动停止并清 deviceAuth
      now = DateTime(2026, 12, 26, 8, 0, 0);
      await vm.startGitHubDeviceAuth();
      vm.startPollingStarVerification(() {});
      hub.nextVerify = const CloudVerifyResult(
        ok: true,
        starred: false,
        sessionToken: 'v1.sess.nostar',
      );
      await vm.verifyStarWithHub(fromPolling: true);
      expect(vm.hubSessionToken, 'v1.sess.nostar');
      expect(vm.isPollingStar, isTrue);

      now = DateTime(2026, 12, 26, 8, 15, 1);
      final callsBefore = hub.verifyCalls;
      await vm.verifyStarWithHub(fromPolling: true);
      expect(vm.isPollingStar, isFalse);
      expect(vm.deviceAuth, isNull);
      expect(vm.hubSessionToken, 'v1.sess.nostar'); // 长期会话保留
      expect(hub.verifyCalls, callsBefore); // 超时后不再发请求
      expect(vm.starAuthMessage, vm.s.starPollTimeoutWithSessionMsg);
      vm.dispose();
    });

    test('Polling stops on expired_token/non-pending error, and 429 manual shows dedicated rate limit message', () async {
      final now = DateTime(2026, 12, 26, 8, 0, 0);
      final hub = _FakeHubService();
      final cache = _MemoryCache();
      final vm = AppViewModel(
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
        clock: () => now,
      );

      await vm.startGitHubDeviceAuth();
      vm.startPollingStarVerification(() {});
      hub.nextVerify = const CloudVerifyResult(
        ok: false,
        pending: false,
        expired: true,
        errorCode: 'expired_token',
        error: 'The device_code has expired.',
      );
      await vm.verifyStarWithHub(fromPolling: true);
      expect(vm.isPollingStar, isFalse);
      expect(vm.deviceAuth, isNull);

      // 429 限流在手动验证时使用独立限流提示，不复用 starPendingMsg
      await vm.startGitHubDeviceAuth();
      hub.nextVerify = const CloudVerifyResult(
        ok: false,
        pending: false,
        slowDown: true,
        errorCode: 'rate_limited',
        error: 'Too many requests',
      );
      await vm.verifyStarWithHub(fromPolling: false);
      expect(hub.lastManualFlag, isTrue);
      expect(vm.starAuthMessage, vm.s.starRateLimitedMsg);
      expect(vm.starAuthMessage, isNot(vm.s.starPendingMsg));

      // 普通服务端非 pending 错误在轮询态立刻停止并展示错误
      vm.startPollingStarVerification(() {});
      hub.nextVerify = const CloudVerifyResult(
        ok: false,
        pending: false,
        error: 'Server misconfigured',
      );
      await vm.verifyStarWithHub(fromPolling: true);
      expect(vm.isPollingStar, isFalse);
      expect(vm.starAuthMessage, 'Server misconfigured');
      vm.dispose();
    });

    test('Active host, UUID, TLS mode and custom nodes persist and restore across restarts', () async {
      final cache = _MemoryCache();
      final hub = _FakeHubService();

      final vm1 = AppViewModel(
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
      );
      vm1.connectExistingNode(
        host: 'node.thestewardly.com',
        uuid: '77B710F4-813A-482F-8126-47FA6685DA13',
        tls: true,
      );
      vm1.addPreferNode(address: '104.16.88.88', port: 443, remark: '我的自选IP');
      await Future<void>.delayed(Duration.zero);
      vm1.dispose();

      // 模拟重启 App：从同一个本地缓存恢复
      final vm2 = AppViewModel(
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
      );
      await Future<void>.delayed(Duration.zero);

      expect(vm2.isDeployed, isTrue);
      expect(vm2.activeHost, 'node.thestewardly.com');
      expect(vm2.activeUuid, '77b710f4-813a-482f-8126-47fa6685da13');
      expect(vm2.activeUseTls, isTrue);
      expect(
        vm2.preferEntries.any(
          (e) => e.address == '104.16.88.88' && e.port == 443 && !e.isBuiltIn,
        ),
        isTrue,
      );
      expect(vm2.deployResult, isNotNull);
      vm2.dispose();
    });

    test('Multi-account deduplication, worker listing, editing state and deletion', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final cache = _MemoryCache();
      final hub = _FakeHubService();
      final cfApi = _FakeCfApi()
        ..accountsByToken = {
          'tok-a1': [
            const CfAccount(
              id: 'acc-1',
              name: 'Alice Account',
              workersSubdomain: 'alice',
              zones: [CfZone(id: 'z1', name: 'alice.com')],
            ),
          ],
          'tok-a2': [
            const CfAccount(
              id: 'acc-1',
              name: 'Alice Account',
              workersSubdomain: 'alice',
              zones: [CfZone(id: 'z1', name: 'alice.com')],
            ),
          ],
          'tok-b': [
            const CfAccount(
              id: 'acc-2',
              name: 'Bob Account',
              workersSubdomain: 'bob',
              zones: [],
            ),
          ],
        }
        ..workersByAcc = {
          'acc-1': [
            const CfWorkerItem(
              scriptName: 'edge',
              uuid: '11111111-2222-3333-4444-555555555555',
              proxyIp: AppViewModel.defaultProxyFallbackPool,
              customDomains: ['node.alice.com'],
              workersDevHost: 'edge.alice.workers.dev',
              templateVersion: '', // 旧版无模板标记 -> 导入 Token 时自动无感升级
              canAutoUpgrade: true,
            ),
          ],
          'acc-2': [],
        };

      final vm = AppViewModel(
        apiService: cfApi,
        hubService: hub,
        localCache: cache,
        hubConfiguredOverride: true,
      );

      // 1) 添加第一个账号：自动升级旧版 Worker 内核并接管活跃节点
      final r1 = await vm.addOrUpdateCfAccount('tok-a1');
      expect(r1.ok, isTrue);
      expect(r1.duplicate, isFalse);
      expect(vm.savedAccounts.length, 1);
      expect(vm.currentSavedAccount!.workers.length, 1);
      expect(
        cfApi.upgradedScripts,
        ['acc-1/edge:11111111-2222-3333-4444-555555555555'],
      );
      expect(
        vm.currentSavedAccount!.workers.first.templateVersion,
        AppConfig.workerTemplateVersion,
      );
      expect(vm.activeHost, 'node.alice.com');

      // 语义版本比较
      expect(compareAppVersions('1.0.8', '1.0.7'), greaterThan(0));
      expect(compareAppVersions('v1.0.7', '1.0.7'), 0);
      expect(compareAppVersions('1.0.6', '1.0.7'), lessThan(0));

      // 2) 添加同一账号的新 Token -> 自动去重并提示 duplicate
      final r2 = await vm.addOrUpdateCfAccount('tok-a2');
      expect(r2.ok, isTrue);
      expect(r2.duplicate, isTrue);
      expect(vm.savedAccounts.length, 1);
      expect(vm.currentSavedAccount!.apiToken, 'tok-a2');

      // 3) 添加第二个不同账号 -> 分类管理
      final r3 = await vm.addOrUpdateCfAccount('tok-b');
      expect(r3.ok, isTrue);
      expect(r3.duplicate, isFalse);
      expect(vm.savedAccounts.length, 2);

      // 4) 切回账号 1，使用节点 -> 编辑回填 -> 删除节点（联动清空当前活跃节点）
      vm.selectSavedAccount('acc-1');
      final worker = vm.currentSavedAccount!.workers.first;
      vm.useWorker(worker);
      expect(vm.activeHost, 'node.alice.com');
      expect(vm.activeUseTls, isTrue);

      vm.startEditWorker(worker);
      expect(vm.editingWorkerName, 'edge');
      expect(vm.subdomainPrefix, 'node');
      expect(vm.enableProxyFallback, isTrue);
      expect(vm.useCustomProxyIp, isFalse);
      expect(vm.useTls, isTrue);

      // 切换为 80 HTTP 后，再次进入编辑页必须记住上次的 80 设置
      vm.toggleActiveTls(false);
      expect(vm.activeUseTls, isFalse);
      vm.startEditWorker(worker);
      expect(vm.useTls, isFalse);

      final delOk = await vm.deleteWorker(worker);
      expect(delOk, isTrue);
      expect(cfApi.deletedScripts, ['acc-1/edge']);
      expect(vm.currentSavedAccount!.workers, isEmpty);
      expect(vm.activeHost, isNull);
      vm.dispose();
    });

    test('parseAccountQuotaGraphql parses daily requests, 24h buckets and missing permission', () {
      final now = DateTime.utc(2026, 12, 27, 9, 30);
      final snap = parseAccountQuotaGraphql(
        accountId: 'acc-1',
        nowUtc: now,
        decoded: {
          'data': {
            'viewer': {
              'accounts': [
                {
                  'todayByScript': [
                    {
                      'dimensions': {'scriptName': 'edge'},
                      'sum': {'requests': 12500, 'errors': 12, 'subrequests': 3400},
                      'quantiles': {'cpuTimeP50': 850.0},
                    },
                    {
                      'dimensions': {'scriptName': 'edge-2'},
                      'sum': {'requests': 2500, 'errors': 0, 'subrequests': 500},
                      'quantiles': {'cpuTimeP50': 400.0},
                    },
                  ],
                  'last24hByHour': [
                    {
                      'dimensions': {
                        'scriptName': 'edge',
                        'datetimeHour': '2026-12-27T09:00:00Z',
                      },
                      'sum': {'requests': 900},
                    },
                  ],
                },
              ],
            },
          },
        },
      );

      expect(snap.ok, isTrue);
      expect(snap.totalRequestsToday, 15000);
      expect(snap.remainingRequests, 85000);
      expect(snap.usedRatio, closeTo(0.15, 0.001));
      expect(snap.byScript['edge']!.requests, 12500);
      expect(snap.byScript['edge']!.cpuP50Ms, closeTo(0.85, 0.01));
      expect(snap.byScript['edge']!.hourlyCounts.last, 900);

      // 缺权限错误被精准识别为 permissionMissing
      final denied = parseAccountQuotaGraphql(
        accountId: 'acc-1',
        nowUtc: now,
        decoded: {
          'errors': [
            {'message': 'not authorized to access account analytics'},
          ],
        },
      );
      expect(denied.permissionMissing, isTrue);
      expect(denied.ok, isFalse);

      // 远端公告解析
      final notice = RemoteNotice.tryParse({
        'id': '2026-12-27-1',
        'date': '2026-12-27',
        'title': '测试公告',
        'title_en': 'Test Notice',
        'items': ['第一条'],
        'items_en': ['Item 1'],
      });
      expect(notice, isNotNull);
      expect(notice!.id, '2026-12-27-1');
      expect(notice.itemsEn, ['Item 1']);
    });
  });
}
