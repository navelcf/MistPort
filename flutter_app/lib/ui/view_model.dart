import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/cf_api_service.dart';
import '../data/file_saver.dart';
import '../data/hub_service.dart';
import '../data/local_cache.dart';
import '../data/models.dart';
import '../data/node_generator.dart';
import '../data/release_checker.dart';
import '../data/tester_service.dart';
import '../data/url_opener.dart';
import '../l10n/app_strings.dart';
import 'theme/mist_theme.dart';

enum DomainMode { custom, workersDev }

/// MistPort 节点管理工作台状态机。
class AppViewModel extends ChangeNotifier {
  AppViewModel({
    CloudflareApiService? apiService,
    TesterService? testerService,
    HubService? hubService,
    LocalCache? localCache,
    this.hubConfiguredOverride,
    DateTime Function()? clock,
  })  : _api = apiService ?? CloudflareApiService(),
        _tester = testerService ?? TesterService(),
        _hub = hubService ?? HubService(),
        _cache = localCache ?? LocalCache(),
        _now = clock ?? DateTime.now {
    userUuid = generateUuidV4();
    // 初始仅预置 1 个高质量默认优选节点；云端精选节点库可通过 Star 解锁
    preferEntries = parsePreferEntries(
      starterPreferLines.join('\n'),
      defaultPort: 80,
      isBuiltIn: true,
    );
    _restoreFromCache();
  }

  final CloudflareApiService _api;
  final TesterService _tester;
  final HubService _hub;
  final LocalCache _cache;
  final bool? hubConfiguredOverride;
  final DateTime Function() _now;

  bool get isHubConfigured => hubConfiguredOverride ?? AppConfig.isHubConfigured;

  // 外观与语言状态（默认纯净浅色 + 石墨柔和灰黑 + 语言跟随系统）
  ThemeMode themeMode = ThemeMode.light;
  MistPreset preset = MistPreset.graphite;
  AppLang lang = AppLang.system;
  int currentTab = 0; // 0 = 节点工作台, 1 = 账号与节点工作台, 2 = 导出配置
  bool hasUnreadNotice = true;
  RemoteNotice? remoteNotice;
  String lastReadNoticeId = '';

  S get s => S(lang);

  // 多账号每日 10 万免费额度与各 Worker 实时流量快照
  Map<String, AccountQuotaSnapshot> accountQuotas = {};
  Set<String> loadingQuotaIds = {};

  // Star 解锁与云端优选同步状态（仅持有 Worker 签发的短期随机 session_token）
  bool starUnlocked = false;
  String hubSessionToken = '';
  DeviceAuthSession? deviceAuth;
  bool isRequestingDeviceCode = false;
  bool isVerifyingStar = false;
  bool isPollingStar = false;
  bool isSyncingCloud = false;
  String? starAuthMessage;
  String cloudUpdatedAt = '';
  List<PreferEntry> cachedCloudNodes = const [];

  Timer? _pollTimer;
  int _pollIntervalSec = 5;
  DateTime? _pollDeadline;
  VoidCallback? _onStarUnlocked;

  // Cloudflare 多账号与节点 Worker 管理状态
  List<SavedCfAccount> savedAccounts = const [];
  String? selectedAccountId;
  /// 记住每个 Worker 最近一次在 MistPort 保存/切换的域名模式与 TLS 开关（避免再次修改时无记忆）
  Map<String, Map<String, dynamic>> workerPrefs = {};
  bool isInspecting = false;
  String? inspectError;
  bool isLoadingWorkers = false;
  String? workersError;
  String? deletingWorkerName;

  /// 新建 / 原地修改 Worker 表单状态
  bool showWorkerEditor = false;
  String? editingWorkerName; // 非空 = 原地修改已有 Worker；null = 新建 Worker

  /// 实测活跃的多地区非 CF 公益反代兜底池（仅在直连同套 CF 站点被拒时按顺序自动轮换回落）。
  static const defaultProxyFallbackPool =
      'bpb.yousef.isegaro.com,ProxyIP.SG.CMLiussss.net,ProxyIP.US.CMLiussss.net,ProxyIP.JP.CMLiussss.net';

  String scriptName = 'edge';
  late String userUuid;
  DomainMode domainMode = DomainMode.workersDev;
  String? selectedZoneId;
  String subdomainPrefix = 'node';
  bool useTls = false;
  bool enableProxyFallback = true;
  bool useCustomProxyIp = false;
  String proxyIp = '';

  String get effectiveProxyIp {
    if (!enableProxyFallback) return '';
    return useCustomProxyIp ? proxyIp.trim() : defaultProxyFallbackPool;
  }

  bool isDeploying = false;
  String? deployError;

  // 工作台核心状态：当前管理的优选节点 + 部署节点结果
  late List<PreferEntry> preferEntries;
  String? activeHost;
  String? activeUuid;
  bool activeUseTls = false;
  DeployResult? deployResult;

  // 诊断与测速状态
  bool isCheckingHealth = false;
  HealthResult? healthResult;
  bool isSpeedTesting = false;
  Map<String, SpeedResult> speedMap = {};
  bool onlyExportAvailable = false;

  /// 当节点列表/加密模式变更后尚未重新导出时，提醒用户重新导出到代理客户端生效。
  bool needsReExport = false;

  bool get isDeployed => activeHost != null && deployResult != null;

  SavedCfAccount? get currentSavedAccount {
    if (savedAccounts.isEmpty) return null;
    return savedAccounts.firstWhere(
      (a) => a.accountId == selectedAccountId,
      orElse: () => savedAccounts.first,
    );
  }

  CfZone? get currentZone {
    final zones = currentSavedAccount?.zones ?? const [];
    if (zones.isEmpty) return null;
    return zones.firstWhere(
      (z) => z.id == selectedZoneId,
      orElse: () => zones.first,
    );
  }

  String get customHostnamePreview {
    final zone = currentZone;
    if (zone == null) return '';
    final prefix = subdomainPrefix.trim();
    return prefix.isEmpty ? zone.name : '$prefix.${zone.name}';
  }

  String get preferText => serializePreferEntries(
        preferEntries,
        defaultPort: activeUseTls ? 443 : 80,
      );

  SpeedResult? get fastestSpeed {
    SpeedResult? best;
    for (final s in speedMap.values) {
      if (!s.ok || s.latencyMs == null) continue;
      if (best == null || s.latencyMs! < best.latencyMs!) {
        best = s;
      }
    }
    return best;
  }

  String? get fastestNodeKey => fastestSpeed?.key;

  /// 根据「仅导出可用节点」开关实时返回要导出的节点集合。
  DeployResult? get exportResult {
    final base = deployResult;
    if (base == null) return null;
    if (!onlyExportAvailable || speedMap.isEmpty) return base;

    final available = base.nodes.where((n) => speedMap[n.key]?.ok == true).toList();
    if (available.isEmpty) return base;

    return DeployResult(
      host: base.host,
      uuid: base.uuid,
      useTls: base.useTls,
      nodes: available,
      vlessAll: available.map((n) => n.uri).join('\n'),
      clashYaml: buildClashYaml(available, userUuid: base.uuid),
    );
  }

  void setThemeMode(ThemeMode mode) {
    if (themeMode == mode) return;
    themeMode = mode;
    notifyListeners();
  }

  void setPreset(MistPreset next) {
    if (preset.id == next.id) return;
    preset = next;
    notifyListeners();
  }

  void setLang(AppLang next) {
    if (lang == next) return;
    lang = next;
    notifyListeners();
  }

  void setTab(int index) {
    if (currentTab == index) return;
    currentTab = index;
    if (index == 2 && needsReExport) {
      needsReExport = false;
    }
    notifyListeners();
  }

  void markExported() {
    if (!needsReExport) return;
    needsReExport = false;
    notifyListeners();
  }

  void markNoticeRead() {
    final currentId = remoteNotice?.id ?? AppConfig.defaultNoticeDate;
    final changed = hasUnreadNotice || lastReadNoticeId != currentId;
    hasUnreadNotice = false;
    lastReadNoticeId = currentId;
    if (changed) {
      notifyListeners();
      unawaited(_persistCache());
    }
  }

  Future<void> refreshRemoteNotice() async {
    final fetched = await fetchRemoteNotice();
    if (fetched == null) return;
    remoteNotice = fetched;
    if (fetched.id.isNotEmpty && fetched.id != lastReadNoticeId) {
      hasUnreadNotice = true;
    }
    notifyListeners();
    unawaited(_persistCache());
  }

  /// 拉取单个 Cloudflare 账号今日免费额度（10 万/天）及各 Worker 详细指标。
  Future<void> refreshAccountQuota({String? accountId}) async {
    final targetId = accountId ?? selectedAccountId;
    if (targetId == null) return;
    final idx = savedAccounts.indexWhere((a) => a.accountId == targetId);
    if (idx == -1) return;
    final acc = savedAccounts[idx];
    if (loadingQuotaIds.contains(targetId)) return;

    loadingQuotaIds = {...loadingQuotaIds, targetId};
    notifyListeners();
    try {
      final snap = await _api.fetchAccountQuota(acc.apiToken, acc.accountId);
      accountQuotas = {...accountQuotas, targetId: snap};
    } catch (_) {
      // 网络异常静默保留旧快照，不打断工作台
    } finally {
      loadingQuotaIds = {...loadingQuotaIds}..remove(targetId);
      notifyListeners();
    }
  }

  /// 并发刷新全部已添加 Cloudflare 账号的今日额度环（多账号一眼对比剩余额度）。
  Future<void> refreshAllAccountQuotas() async {
    if (savedAccounts.isEmpty) return;
    await Future.wait([
      for (final acc in savedAccounts) refreshAccountQuota(accountId: acc.accountId),
    ]);
  }

  @override
  void dispose() {
    stopPollingStarVerification();
    super.dispose();
  }

  Future<void> _restoreFromCache() async {
    final data = await _cache.read();
    if (data.isNotEmpty) {
      lastReadNoticeId = (data['last_read_notice_id'] ?? '').toString();
      final rawNotice = data['remote_notice'];
      if (rawNotice is Map) {
        remoteNotice = RemoteNotice.tryParse(Map<String, dynamic>.from(rawNotice));
      }
      if (lastReadNoticeId.isNotEmpty) {
        hasUnreadNotice = remoteNotice != null &&
            remoteNotice!.id.isNotEmpty &&
            remoteNotice!.id != lastReadNoticeId;
      }
    }
    if (data.isEmpty) {
      unawaited(refreshRemoteNotice());
      return;
    }

    // 0. 恢复已保存的多 Cloudflare 账号与各 Worker 的域名/TLS 偏好
    final rawPrefs = data['worker_prefs'];
    if (rawPrefs is Map) {
      workerPrefs = {
        for (final entry in rawPrefs.entries)
          if (entry.value is Map)
            entry.key.toString(): Map<String, dynamic>.from(entry.value as Map),
      };
    }
    final rawSavedAccs = (data['saved_accounts'] as List?) ?? const [];
    if (rawSavedAccs.isNotEmpty) {
      savedAccounts = [
        for (final item in rawSavedAccs)
          if (item is Map<String, dynamic>) SavedCfAccount.fromJson(item),
      ].where((a) => a.accountId.isNotEmpty && a.apiToken.isNotEmpty).toList();
      final lastAccId = (data['active_account_id'] ?? '').toString();
      if (savedAccounts.isNotEmpty) {
        selectedAccountId = savedAccounts.any((a) => a.accountId == lastAccId)
            ? lastAccId
            : savedAccounts.first.accountId;
        final zones = currentSavedAccount?.zones ?? const [];
        selectedZoneId = zones.isNotEmpty ? zones.first.id : null;
      }
    }

    // 1. 恢复上次部署/导入的主力节点与加密模式
    final savedHost = (data['active_host'] ?? '').toString().trim();
    final savedUuid = (data['active_uuid'] ?? '').toString().trim().toLowerCase();
    final savedTls = data['active_use_tls'] == true;
    if (savedHost.isNotEmpty && savedUuid.isNotEmpty) {
      activeHost = savedHost;
      activeUuid = savedUuid;
      activeUseTls = savedTls;
      useTls = savedTls;
      userUuid = savedUuid;
      _syncPortsForTls(savedTls);
    }

    // 2. 恢复用户手动添加的自选节点
    final rawCustom = (data['custom_nodes'] as List?) ?? const [];
    if (rawCustom.isNotEmpty) {
      final seen = preferEntries.map((e) => '${e.address.toLowerCase()}:${e.port}').toSet();
      final restored = <PreferEntry>[];
      for (final item in rawCustom) {
        if (item is! Map<String, dynamic>) continue;
        final parsed = PreferEntry.fromJson({...item, 'isBuiltIn': false});
        if (parsed.address.isEmpty) continue;
        final k = '${parsed.address.toLowerCase()}:${parsed.port}';
        if (seen.add(k)) restored.add(parsed);
      }
      if (restored.isNotEmpty) {
        preferEntries = [...preferEntries, ...restored];
      }
    }

    // 3. 恢复 Star 会话与云端优选缓存
    hubSessionToken = (data['session_token'] ?? '').toString();
    starUnlocked = isHubConfigured
        ? (data['star_unlocked'] == true && hubSessionToken.isNotEmpty)
        : (data['star_unlocked'] == true);
    cloudUpdatedAt = (data['cloud_updated_at'] ?? '').toString();
    final rawNodes = (data['cloud_nodes'] as List?) ?? const [];
    cachedCloudNodes = [
      for (final item in rawNodes)
        if (item is Map<String, dynamic>) PreferEntry.fromJson(item),
    ];
    if (starUnlocked && cachedCloudNodes.isNotEmpty) {
      _replaceCloudEntries(cachedCloudNodes);
    }
    _rebuildDeployResult();
    notifyListeners();

    // 启动静默刷新当前选中的 Cloudflare 账号节点列表，并自动平滑升级旧版 MistPort Worker 内核
    if (currentSavedAccount != null) {
      unawaited(refreshAccountWorkers(silent: true, autoUpgrade: true));
      unawaited(refreshAllAccountQuotas());
    }
    unawaited(refreshRemoteNotice());

    // 启动静默保鲜：若已验证且距离上次拉取超过 30 分钟，后台刷新一次（失败无感保留缓存）
    if (isHubConfigured &&
        starUnlocked &&
        hubSessionToken.isNotEmpty &&
        _isCloudCacheStale()) {
      unawaited(refreshCloudRoutes(silent: true));
    }
  }

  bool _isCloudCacheStale() {
    if (cloudUpdatedAt.isEmpty || cachedCloudNodes.isEmpty) return true;
    final parsed = DateTime.tryParse(cloudUpdatedAt);
    if (parsed == null) return true;
    return DateTime.now().toUtc().difference(parsed.toUtc()) > const Duration(minutes: 30);
  }

  Future<void> _persistCache() async {
    await _cache.write({
      'star_unlocked': starUnlocked,
      'session_token': hubSessionToken,
      'cloud_updated_at': cloudUpdatedAt,
      'cloud_nodes': [for (final n in cachedCloudNodes) n.toJson()],
      'saved_accounts': [for (final a in savedAccounts) a.toJson()],
      'active_account_id': selectedAccountId ?? '',
      'last_read_notice_id': lastReadNoticeId,
      if (remoteNotice != null) 'remote_notice': remoteNotice!.toJson(),
      'worker_prefs': workerPrefs,
      'active_host': activeHost ?? '',
      'active_uuid': activeUuid ?? '',
      'active_use_tls': activeUseTls,
      'custom_nodes': [
        for (final e in preferEntries)
          if (!e.isBuiltIn) e.toJson(),
      ],
    });
  }

  Future<bool> unlockByStar({bool openBrowser = true}) async {
    var opened = false;
    if (openBrowser) {
      opened = await openExternalUrl(
        AppConfig.githubRepoUrl,
        allowedHosts: const {'github.com'},
      );
    }
    starUnlocked = true;
    notifyListeners();
    await _persistCache();
    return opened;
  }

  /// 发起 GitHub Device Flow（仅在配置了 AppConfig.hubBaseUrl 时使用）。
  Future<bool> startGitHubDeviceAuth() async {
    stopPollingStarVerification();
    isRequestingDeviceCode = true;
    starAuthMessage = null;
    notifyListeners();
    try {
      deviceAuth = await _hub.requestDeviceCode();
      _pollIntervalSec = deviceAuth!.interval.clamp(5, 30);
      return true;
    } catch (e) {
      starAuthMessage = e.toString();
      return false;
    } finally {
      isRequestingDeviceCode = false;
      notifyListeners();
    }
  }

  /// 启动 Device Flow 自动轮询（支持 slow_down 自动退避；无论是否已换取 session，均按授权码有效期截止）。
  void startPollingStarVerification(VoidCallback onUnlocked) {
    if (!isHubConfigured) return;
    if (deviceAuth == null && hubSessionToken.isEmpty) return;
    _onStarUnlocked = onUnlocked;
    _pollDeadline = deviceAuth?.expiresAt ?? _now().add(const Duration(minutes: 15));
    _pollTimer?.cancel();
    isPollingStar = true;
    notifyListeners();
    _scheduleNextPoll();
  }

  bool _isDeviceCodeExpired() {
    final expiresAt = deviceAuth?.expiresAt;
    return expiresAt != null && _now().isAfter(expiresAt);
  }

  bool _isPollDeadlineReached() {
    if (_isDeviceCodeExpired()) return true;
    return _pollDeadline != null && _now().isAfter(_pollDeadline!);
  }

  void _stopPollingDueToTimeout() {
    final hadSession = hubSessionToken.isNotEmpty;
    deviceAuth = null;
    starAuthMessage = hadSession
        ? s.starPollTimeoutWithSessionMsg
        : s.t('授权码已过期，请重新获取授权码。', 'Device code expired. Please request a new code.');
    stopPollingStarVerification();
    notifyListeners();
  }

  void _scheduleNextPoll() {
    _pollTimer?.cancel();
    if (!isPollingStar) return;
    _pollTimer = Timer(Duration(seconds: _pollIntervalSec), () async {
      if (!isPollingStar) return;
      if (_isPollDeadlineReached()) {
        _stopPollingDueToTimeout();
        return;
      }
      final ok = await verifyStarWithHub(fromPolling: true);
      if (ok) {
        final cb = _onStarUnlocked;
        stopPollingStarVerification();
        cb?.call();
        return;
      }
      if (!isPollingStar || (deviceAuth == null && hubSessionToken.isEmpty)) {
        stopPollingStarVerification();
        return;
      }
      if (_isPollDeadlineReached()) {
        _stopPollingDueToTimeout();
        return;
      }
      _scheduleNextPoll();
    });
  }

  void stopPollingStarVerification() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollDeadline = null;
    _onStarUnlocked = null;
    if (isPollingStar) {
      isPollingStar = false;
      notifyListeners();
    }
  }

  /// 向 Hub Worker 校验用户是否已 Star 仓库；通过后解锁并拉取云端实时优选榜单。
  Future<bool> verifyStarWithHub({bool fromPolling = false}) async {
    if (isVerifyingStar) return false;

    // 轮询态超过本次授权截止时间，无论是否已换取 session 均立即停止，防止无限轮询
    if (fromPolling && _isPollDeadlineReached()) {
      _stopPollingDueToTimeout();
      return false;
    }
    // 尚未换取 session 且本地授权码已过期：手动点击验证同样直接拦截，不绕过有效期上限
    if (hubSessionToken.isEmpty && _isDeviceCodeExpired()) {
      deviceAuth = null;
      stopPollingStarVerification();
      starAuthMessage = s.t('授权码已过期，请重新获取授权码。', 'Device code expired. Please request a new code.');
      notifyListeners();
      return false;
    }

    isVerifyingStar = true;
    if (!fromPolling) starAuthMessage = null;
    notifyListeners();
    try {
      final res = await _hub.verifyStar(
        deviceCode: hubSessionToken.isEmpty ? (deviceAuth?.deviceCode ?? '') : '',
        sessionToken: hubSessionToken,
        manual: !fromPolling,
      );
      if (res.sessionToken.isNotEmpty) {
        hubSessionToken = res.sessionToken;
      }
      final isDenied = res.errorCode == 'access_denied';
      final isCodeExpired = res.errorCode == 'expired_token';
      if (res.expired || isDenied || isCodeExpired) {
        if (hubSessionToken.isNotEmpty && !isDenied && !isCodeExpired) {
          hubSessionToken = '';
          starUnlocked = false;
          await _persistCache();
        }
        deviceAuth = null;
        stopPollingStarVerification();
        starAuthMessage = isDenied
            ? s.t('你已取消 GitHub 授权，请重新获取授权码。', 'GitHub authorization was denied. Please request a new code.')
            : s.t('授权已过期，请重新获取授权码。', 'Authorization expired. Please request a new code.');
        return false;
      }
      final isRateLimited = res.errorCode == 'rate_limited' || (!res.ok && res.slowDown && !res.pending);
      if (isRateLimited) {
        _pollIntervalSec = (_pollIntervalSec + 10).clamp(10, 45);
        if (!fromPolling) {
          starAuthMessage = s.starRateLimitedMsg;
        }
        return false;
      }
      if (res.slowDown) {
        _pollIntervalSec = (_pollIntervalSec + 5).clamp(5, 30);
      }
      if (res.pending) {
        if (!fromPolling) {
          starAuthMessage = s.starPendingMsg;
        }
        return false;
      }
      if (!res.ok) {
        // 非 pending 的真实失败：立刻停止轮询并展示错误，避免无限空转
        stopPollingStarVerification();
        starAuthMessage = res.error.isNotEmpty
            ? res.error
            : s.t('验证失败，请稍后重试。', 'Verification failed. Please retry.');
        return false;
      }
      if (!res.starred) {
        // 已拿到长期加密 session 但尚未点 Star：降频至 30 秒并在 _pollDeadline 截止，持久化保留 session
        _pollIntervalSec = 30;
        starAuthMessage = s.starNotYetMsg;
        await _persistCache();
        return false;
      }

      // 确认已 Star：解锁、清掉临时 deviceAuth 并用云端最新优选榜单刷新列表
      starUnlocked = true;
      deviceAuth = null;
      starAuthMessage = null;
      cloudUpdatedAt = res.updatedAt;
      if (res.nodes.isNotEmpty) {
        cachedCloudNodes = res.nodes;
        _replaceCloudEntries(res.nodes, markDirty: true);
      }
      await _persistCache();
      return true;
    } catch (e) {
      if (fromPolling) {
        stopPollingStarVerification();
      }
      starAuthMessage = s.t('连接验证服务失败：$e', 'Hub request failed: $e');
      return false;
    } finally {
      isVerifyingStar = false;
      notifyListeners();
    }
  }

  /// 刷新云端最新优选榜单（无状态滑动续签 session_token；断网/502 时保留解锁并回退缓存）。
  Future<(int count, bool fromCloud, String? note)> refreshCloudRoutes({
    bool silent = false,
  }) async {
    if (!isHubConfigured) {
      return (
        0,
        false,
        s.t(
          '尚未配置云端 Hub 地址（lib/config.dart -> hubBaseUrl），当前仅保留默认起步节点与自选节点。',
          'Cloud Hub URL is not configured yet (lib/config.dart -> hubBaseUrl).',
        ),
      );
    }

    if (hubSessionToken.isNotEmpty) {
      if (!silent) {
        isSyncingCloud = true;
        notifyListeners();
      }
      try {
        final res = await _hub.fetchPresets(hubSessionToken);
        // 同步保存 Worker 无状态重签的 365 天滑动 session_token
        var tokenUpdated = false;
        if (res.sessionToken.isNotEmpty && res.sessionToken != hubSessionToken) {
          hubSessionToken = res.sessionToken;
          tokenUpdated = true;
        }
        if (res.ok && res.starred && res.nodes.isNotEmpty) {
          cloudUpdatedAt = res.updatedAt;
          cachedCloudNodes = res.nodes;
          final count = _replaceCloudEntries(res.nodes, markDirty: !silent);
          await _persistCache();
          if (count == 0) {
            return (0, true, _incompatiblePortNote());
          }
          return (count, true, null);
        }
        if (res.expired) {
          hubSessionToken = '';
          starUnlocked = false;
          await _persistCache();
          return (
            0,
            false,
            s.t('GitHub 授权已失效，请重新验证 Star。', 'GitHub authorization expired. Please re-verify Star.'),
          );
        }
        if (res.notStarred) {
          // 取消 Star 仅锁云端池，保留加密 session_token，重新点回 Star 后无需重新授权即可恢复
          starUnlocked = false;
          await _persistCache();
          return (0, false, s.starNotYetMsg);
        }
        if (tokenUpdated) {
          await _persistCache();
        }
        // 其他网络 / 502 / GitHub API 临时错误：绝不误撤销已解锁状态，保留本地缓存
        if (cachedCloudNodes.isNotEmpty) {
          final count = _replaceCloudEntries(cachedCloudNodes);
          return (
            count,
            false,
            s.t('云端校验暂时繁忙，已保留本地缓存节点，稍后再试。', 'Cloud service busy; keeping cached routes.'),
          );
        }
        return (
          0,
          false,
          s.t('云端暂时繁忙，请稍后再试。', 'Cloud service temporarily busy. Please retry later.'),
        );
      } catch (_) {
        if (cachedCloudNodes.isNotEmpty) {
          final count = _replaceCloudEntries(cachedCloudNodes);
          return (
            count,
            false,
            s.t('云端暂时不可达，已回退使用上次缓存的优选节点。', 'Cloud unreachable; restored last cached routes.'),
          );
        }
        return (
          0,
          false,
          s.t('云端暂时不可达，当前继续使用默认节点。', 'Cloud unreachable; keeping default route.'),
        );
      } finally {
        if (!silent) {
          isSyncingCloud = false;
          notifyListeners();
        }
      }
    }

    if (cachedCloudNodes.isNotEmpty) {
      final count = _replaceCloudEntries(cachedCloudNodes);
      if (count == 0) return (0, false, _incompatiblePortNote());
      return (count, false, null);
    }
    return (0, false, null);
  }

  String _incompatiblePortNote() => activeUseTls
      ? s.t(
          '当前 443 TLS 模式暂无兼容的云端节点，请稍后再试。',
          'No cloud routes currently support 443 TLS. Please retry later.',
        )
      : s.t(
          '当前非 TLS（80 端口）模式暂无兼容的云端节点，建议绑定自定义域名开启 443 TLS 或稍后再试。',
          'No cloud routes currently support non-TLS (port 80). Enable custom domain 443 TLS or retry later.',
        );

  /// 用最新云端节点替换旧云端节点，同时 100% 保留默认起步节点和用户自己手动添加的节点。
  /// 严格对齐 scanner 实测端口：只保留支持当前模式端口（443 TLS / 80 HTTP）的节点，绝不塞入不兼容端口的坏节点。
  int _replaceCloudEntries(List<PreferEntry> incoming, {bool markDirty = false}) {
    final targetPort = activeUseTls ? 443 : 80;
    final kept = preferEntries
        .where((e) => !e.isBuiltIn || e.source == null)
        .toList();
    final seenAddrs = kept.map((e) => e.address.toLowerCase()).toSet();

    final matched = incoming
        .where((item) => item.supportedPorts.contains(targetPort))
        .toList();

    final freshCloud = <PreferEntry>[];
    for (final item in matched) {
      if (item.address.isEmpty) continue;
      final lower = item.address.toLowerCase();
      if (seenAddrs.contains(lower)) continue;
      seenAddrs.add(lower);
      freshCloud.add(
        PreferEntry(
          address: item.address,
          port: targetPort,
          remark: item.remark,
          isBuiltIn: true,
          remarkEn: item.remarkEn,
          cloudRttMs: item.cloudRttMs,
          cloudRegion: item.cloudRegion,
          source: item.source ?? 'cloud',
          supportedPorts: item.supportedPorts,
        ),
      );
    }

    preferEntries = [...kept, ...freshCloud];
    speedMap.removeWhere((key, _) =>
        !preferEntries.any((e) => '${e.address}:${e.port}' == key));
    if (markDirty && isDeployed && freshCloud.isNotEmpty) {
      needsReExport = true;
    }
    _rebuildDeployResult();
    notifyListeners();
    return freshCloud.length;
  }

  void regenerateUuid() {
    userUuid = generateUuidV4();
    notifyListeners();
  }

  void selectSavedAccount(String accountId) {
    if (!savedAccounts.any((a) => a.accountId == accountId)) return;
    selectedAccountId = accountId;
    showWorkerEditor = false;
    editingWorkerName = null;
    deployError = null;
    workersError = null;
    final zones = currentSavedAccount?.zones ?? const [];
    selectedZoneId = zones.isNotEmpty ? zones.first.id : null;
    if (zones.isNotEmpty) {
      domainMode = DomainMode.custom;
      useTls = true;
    } else {
      domainMode = DomainMode.workersDev;
      useTls = false;
    }
    notifyListeners();
    unawaited(_persistCache());
    unawaited(refreshAccountWorkers());
  }

  /// 添加新的 Cloudflare API Token（自动按 accountId 去重：同账号提示不重复，不同账号分类管理）。
  Future<({bool ok, bool duplicate, String message})> addOrUpdateCfAccount(
    String rawToken, {
    String manualAccountId = '',
  }) async {
    final token = rawToken.trim();
    if (token.isEmpty) {
      inspectError = s.t('请先粘贴你的 Cloudflare API Token', 'Please paste your Cloudflare API Token');
      notifyListeners();
      return (ok: false, duplicate: false, message: inspectError!);
    }

    isInspecting = true;
    inspectError = null;
    notifyListeners();

    try {
      final fetched = await _api.inspectAccounts(
        token,
        manualAccountId: manualAccountId.trim(),
      );
      if (fetched.isEmpty) {
        inspectError = s.t('未查询到可用账号', 'No Cloudflare accounts found');
        return (ok: false, duplicate: false, message: inspectError!);
      }

      final updatedList = [...savedAccounts];
      var addedCount = 0;
      var duplicateCount = 0;
      String? targetAccId;

      for (final acc in fetched) {
        targetAccId ??= acc.id;
        final existingIdx = updatedList.indexWhere((e) => e.accountId == acc.id);
        if (existingIdx != -1) {
          duplicateCount += 1;
          updatedList[existingIdx] = updatedList[existingIdx].copyWith(
            accountName: acc.name,
            apiToken: token,
            workersSubdomain: acc.workersSubdomain,
            zones: acc.zones,
          );
        } else {
          addedCount += 1;
          updatedList.add(
            SavedCfAccount(
              accountId: acc.id,
              accountName: acc.name,
              apiToken: token,
              workersSubdomain: acc.workersSubdomain,
              zones: acc.zones,
            ),
          );
        }
      }

      savedAccounts = updatedList;
      if (targetAccId != null) {
        selectedAccountId = targetAccId;
        final zones = currentSavedAccount?.zones ?? const [];
        selectedZoneId = zones.isNotEmpty ? zones.first.id : null;
      }
      showWorkerEditor = false;
      editingWorkerName = null;
      notifyListeners();

      await refreshAccountWorkers(accountId: selectedAccountId);
      unawaited(refreshAccountQuota(accountId: selectedAccountId));
      final (:upgraded, :skipped) = await _autoUpgradeOutdatedWorkers(
        accountId: selectedAccountId,
      );
      // 重装新版或新导入 Token 时，若工作台尚无活跃节点且账号下已有 MistPort 节点，顺手直接接管最新节点
      if (activeHost == null) {
        final existingWorkers = currentSavedAccount?.workers ?? const [];
        if (existingWorkers.isNotEmpty) {
          useWorker(existingWorkers.first);
        }
      }
      await _persistCache();

      final upgradeBuf = StringBuffer();
      if (upgraded > 0) {
        upgradeBuf.write(
          s.t(
            '，并已自动将 $upgraded 个旧版节点平滑升级至最新内核（UUID 与域名不变）',
            ', and auto-upgraded $upgraded outdated worker(s) in place (UUID & domain unchanged)',
          ),
        );
      }
      if (skipped > 0) {
        upgradeBuf.write(
          s.t(
            '；另有 $skipped 个含自定义机密或资源绑定的节点已跳过自动升级以防丢失配置',
            '; skipped $skipped worker(s) with custom secret/resource bindings to preserve them',
          ),
        );
      }
      final upgradeNote = upgradeBuf.toString();

      if (addedCount == 0 && duplicateCount > 0) {
        return (
          ok: true,
          duplicate: true,
          message: s.t(
            '该 Cloudflare 账号已存在（已自动更新 Token 并刷新节点列表$upgradeNote）。',
            'This Cloudflare account already exists (Token & workers refreshed$upgradeNote).',
          ),
        );
      }
      return (
        ok: true,
        duplicate: false,
        message: s.t(
          '已成功添加 $addedCount 个 Cloudflare 账号$upgradeNote！',
          'Added $addedCount Cloudflare account(s)$upgradeNote!',
        ),
      );
    } catch (e) {
      inspectError = e.toString();
      return (ok: false, duplicate: false, message: inspectError!);
    } finally {
      isInspecting = false;
      notifyListeners();
    }
  }

  Future<void> removeSavedAccount(String accountId) async {
    savedAccounts = savedAccounts.where((a) => a.accountId != accountId).toList();
    if (selectedAccountId == accountId) {
      selectedAccountId = savedAccounts.isNotEmpty ? savedAccounts.first.accountId : null;
      showWorkerEditor = false;
      editingWorkerName = null;
      final zones = currentSavedAccount?.zones ?? const [];
      selectedZoneId = zones.isNotEmpty ? zones.first.id : null;
    }
    notifyListeners();
    await _persistCache();
  }

  /// 自动检测并原地升级当前账号下脚本版本落后的显式 MistPort Worker：
  /// 只升级无不可回写机密/资源绑定的节点，其余安全跳过并提示，绝不丢弃用户绑定。
  Future<({int upgraded, int skipped})> _autoUpgradeOutdatedWorkers({
    String? accountId,
  }) async {
    final targetId = accountId ?? selectedAccountId;
    if (targetId == null) return (upgraded: 0, skipped: 0);
    final idx = savedAccounts.indexWhere((a) => a.accountId == targetId);
    if (idx == -1) return (upgraded: 0, skipped: 0);
    final acc = savedAccounts[idx];
    final outdated = acc.workers
        .where((w) => w.templateVersion != AppConfig.workerTemplateVersion)
        .toList();
    if (outdated.isEmpty) return (upgraded: 0, skipped: 0);

    var skipped = 0;
    final eligible = <CfWorkerItem>[];
    for (final w in outdated) {
      if (!w.canAutoUpgrade) {
        skipped += 1;
      } else {
        eligible.add(w);
      }
    }
    if (eligible.isEmpty) return (upgraded: 0, skipped: skipped);

    String jsCode;
    try {
      jsCode = await rootBundle.loadString('assets/worker_template.js');
    } catch (_) {
      return (upgraded: 0, skipped: skipped);
    }

    var upgraded = 0;
    final updatedNames = <String>{};
    for (final w in eligible) {
      try {
        final ok = await _api.upgradeWorkerScript(
          apiToken: acc.apiToken,
          accountId: acc.accountId,
          scriptName: w.scriptName,
          jsCode: jsCode,
          userUuid: w.uuid,
          proxyIp: w.proxyIp,
        );
        if (ok) {
          upgraded += 1;
          updatedNames.add(w.scriptName);
        } else {
          skipped += 1;
        }
      } catch (_) {
        // 单个节点升级失败不阻断账号导入，下次可手动修改重试
      }
    }

    if (updatedNames.isNotEmpty) {
      final latestIdx = savedAccounts.indexWhere((a) => a.accountId == targetId);
      if (latestIdx != -1) {
        final copy = [...savedAccounts];
        copy[latestIdx] = copy[latestIdx].copyWith(
          workers: [
            for (final w in copy[latestIdx].workers)
              updatedNames.contains(w.scriptName)
                  ? w.copyWith(templateVersion: AppConfig.workerTemplateVersion)
                  : w,
          ],
        );
        savedAccounts = copy;
        notifyListeners();
      }
    }
    return (upgraded: upgraded, skipped: skipped);
  }

  /// 拉取当前账号下属于 MistPort 的节点 Worker（自动屏蔽账号里其他用途的业务 Worker）。
  /// 当 [autoUpgrade] 为 true（例如覆盖安装新版 App 后首次启动静默刷新）时，
  /// 自动将脚本版本落后的显式 MistPort 节点原地平滑升级至最新内核（保留 UUID / PROXYIP / 域名）。
  Future<void> refreshAccountWorkers({
    String? accountId,
    bool silent = false,
    bool autoUpgrade = false,
  }) async {
    final targetId = accountId ?? selectedAccountId;
    if (targetId == null) return;
    final idx = savedAccounts.indexWhere((a) => a.accountId == targetId);
    if (idx == -1) return;
    final acc = savedAccounts[idx];

    if (!silent) {
      isLoadingWorkers = true;
      workersError = null;
      notifyListeners();
    }

    try {
      final workers = await _api.listMistPortWorkers(
        acc.apiToken,
        acc.accountId,
        workersSubdomain: acc.workersSubdomain,
      );
      final latestIdx = savedAccounts.indexWhere((a) => a.accountId == targetId);
      if (latestIdx != -1) {
        final copy = [...savedAccounts];
        copy[latestIdx] = copy[latestIdx].copyWith(workers: workers);
        savedAccounts = copy;
        if (autoUpgrade) {
          await _autoUpgradeOutdatedWorkers(accountId: targetId);
        }
        await _persistCache();
      }
    } catch (e) {
      if (!silent) {
        workersError = e.toString();
      }
    } finally {
      if (!silent) {
        isLoadingWorkers = false;
        notifyListeners();
      } else {
        notifyListeners();
      }
    }
  }

  void startCreateWorker() {
    editingWorkerName = null;
    showWorkerEditor = true;
    deployError = null;
    scriptName = _suggestNewWorkerName();
    userUuid = generateUuidV4();
    final zones = currentSavedAccount?.zones ?? const [];
    if (zones.isNotEmpty) {
      domainMode = DomainMode.custom;
      selectedZoneId = zones.first.id;
      subdomainPrefix = 'node';
      useTls = true;
    } else {
      domainMode = DomainMode.workersDev;
      selectedZoneId = null;
      useTls = false;
    }
    enableProxyFallback = true;
    useCustomProxyIp = false;
    proxyIp = '';
    notifyListeners();
  }

  String _suggestNewWorkerName() {
    final existing =
        (currentSavedAccount?.workers ?? const []).map((w) => w.scriptName).toSet();
    if (!existing.contains('edge')) return 'edge';
    for (var i = 2; i <= 20; i++) {
      final candidate = 'edge-$i';
      if (!existing.contains(candidate)) return candidate;
    }
    return 'edge-node';
  }

  void startEditWorker(CfWorkerItem item) {
    editingWorkerName = item.scriptName;
    showWorkerEditor = true;
    deployError = null;
    scriptName = item.scriptName;
    userUuid = item.uuid.isNotEmpty ? item.uuid : generateUuidV4();

    final zones = currentSavedAccount?.zones ?? const [];
    CfZone? matchedZone;
    String matchedPrefix = 'node';
    if (item.customDomains.isNotEmpty && zones.isNotEmpty) {
      final host = item.customDomains.first.toLowerCase();
      for (final z in zones) {
        final zName = z.name.toLowerCase();
        if (host == zName || host.endsWith('.$zName')) {
          matchedZone = z;
          final suffix = '.${z.name.toLowerCase()}';
          matchedPrefix = host.endsWith(suffix)
              ? host.substring(0, host.length - suffix.length)
              : '';
          break;
        }
      }
    }

    // 优先还原该 Worker 最近一次在本机保存/切换的域名模式与 443/80 偏好
    final pref = workerPrefs[item.scriptName];
    final curHost = activeHost?.toLowerCase() ?? '';
    final isCurrentlyActive = curHost.isNotEmpty &&
        (curHost == item.workersDevHost.toLowerCase() ||
            item.customDomains.any((d) => d.toLowerCase() == curHost));

    if (matchedZone != null) {
      selectedZoneId = matchedZone.id;
      subdomainPrefix = matchedPrefix;
    }

    if (pref != null) {
      final prefMode = pref['domainMode']?.toString();
      domainMode = (prefMode == 'custom' && matchedZone != null) ||
              (prefMode == 'custom' && zones.isNotEmpty)
          ? DomainMode.custom
          : DomainMode.workersDev;
      useTls = pref['useTls'] == true;
    } else if (isCurrentlyActive) {
      final usingWorkersDev = curHost == item.workersDevHost.toLowerCase();
      domainMode = usingWorkersDev || matchedZone == null
          ? DomainMode.workersDev
          : DomainMode.custom;
      useTls = activeUseTls;
    } else if (matchedZone != null) {
      domainMode = DomainMode.custom;
      useTls = true;
    } else {
      domainMode = DomainMode.workersDev;
      useTls = false;
    }

    final cleanProxy = item.proxyIp.trim();
    if (cleanProxy.isEmpty) {
      enableProxyFallback = false;
      useCustomProxyIp = false;
      proxyIp = '';
    } else if (cleanProxy == defaultProxyFallbackPool) {
      enableProxyFallback = true;
      useCustomProxyIp = false;
      proxyIp = '';
    } else {
      enableProxyFallback = true;
      useCustomProxyIp = true;
      proxyIp = cleanProxy;
    }
    notifyListeners();
  }

  void closeWorkerEditor() {
    showWorkerEditor = false;
    editingWorkerName = null;
    deployError = null;
    notifyListeners();
  }

  /// 一键把账号列表中的某个节点设为当前主力节点，直接切到工作台测速与导出。
  /// 若本机记住了该节点上次保存的域名模式（如免费 workers.dev + 80 HTTP），优先按偏好还原。
  void useWorker(CfWorkerItem item) {
    final pref = workerPrefs[item.scriptName];
    String host = item.preferredHost.trim();
    bool tls = item.useTls;
    if (pref != null) {
      final mode = pref['domainMode']?.toString();
      if (mode == 'workersDev' && item.workersDevHost.trim().isNotEmpty) {
        host = item.workersDevHost.trim();
        tls = pref['useTls'] == true;
      } else if (mode == 'custom' && item.customDomains.isNotEmpty) {
        host = item.customDomains.first.trim();
        tls = pref['useTls'] != false;
      }
    }
    if (host.isEmpty || item.uuid.isEmpty) return;
    connectExistingNode(host: host, uuid: item.uuid, tls: tls);
    setTab(0);
  }

  Future<bool> deleteWorker(CfWorkerItem item) async {
    final acc = currentSavedAccount;
    if (acc == null || deletingWorkerName != null) return false;
    deletingWorkerName = item.scriptName;
    workersError = null;
    notifyListeners();
    try {
      await _api.deleteWorker(acc.apiToken, acc.accountId, item.scriptName);
      final idx = savedAccounts.indexWhere((a) => a.accountId == acc.accountId);
      if (idx != -1) {
        final copy = [...savedAccounts];
        copy[idx] = copy[idx].copyWith(
          workers: copy[idx]
              .workers
              .where((w) => w.scriptName != item.scriptName)
              .toList(),
        );
        savedAccounts = copy;
      }
      if (editingWorkerName == item.scriptName) {
        closeWorkerEditor();
      }
      // 如果删除的正好是当前在用的主力节点，同步清理当前工作台
      final deletedHosts = {
        ...item.customDomains.map((e) => e.toLowerCase()),
        if (item.workersDevHost.isNotEmpty) item.workersDevHost.toLowerCase(),
      };
      if (activeHost != null && deletedHosts.contains(activeHost!.toLowerCase())) {
        activeHost = null;
        activeUuid = null;
        deployResult = null;
        healthResult = null;
        speedMap = {};
      }
      await _persistCache();
      return true;
    } catch (e) {
      workersError = s.t('删除失败：$e', 'Delete failed: $e');
      return false;
    } finally {
      deletingWorkerName = null;
      notifyListeners();
    }
  }

  void setDomainMode(DomainMode mode) {
    domainMode = mode;
    useTls = mode == DomainMode.custom;
    notifyListeners();
  }

  void setZone(String? zoneId) {
    selectedZoneId = zoneId;
    notifyListeners();
  }

  void setUseTls(bool value) {
    useTls = value;
    notifyListeners();
  }

  void setEnableProxyFallback(bool value) {
    if (enableProxyFallback == value) return;
    enableProxyFallback = value;
    notifyListeners();
  }

  void setUseCustomProxyIp(bool value) {
    if (useCustomProxyIp == value) return;
    useCustomProxyIp = value;
    notifyListeners();
  }

  void setOnlyExportAvailable(bool value) {
    onlyExportAvailable = value;
    notifyListeners();
  }

  /// 直接导入已有节点信息（老用户无需重新部署，可直接进入工作台管理优选节点与测速）。
  void connectExistingNode({
    required String host,
    required String uuid,
    required bool tls,
  }) {
    activeHost = host.trim();
    activeUuid = uuid.trim().toLowerCase();
    activeUseTls = tls;
    useTls = tls;
    userUuid = activeUuid!;
    _syncPortsForTls(tls);
    healthResult = null;
    speedMap = {};
    _rebuildDeployResult();
    notifyListeners();
    unawaited(_persistCache());
  }

  void addPreferNode({
    required String address,
    int? port,
    String remark = '',
  }) {
    final cleanAddr = address.trim();
    if (cleanAddr.isEmpty) return;
    final p = port ?? (activeUseTls ? 443 : 80);
    final label = remark.trim().isEmpty ? cleanAddr : remark.trim();
    preferEntries = [
      ...preferEntries,
      PreferEntry(address: cleanAddr, port: p, remark: label),
    ];
    if (isDeployed) needsReExport = true;
    _rebuildDeployResult();
    notifyListeners();
    unawaited(_persistCache());
  }

  void removePreferNode(int index) {
    if (index < 0 || index >= preferEntries.length) return;
    final removed = preferEntries[index];
    preferEntries = [...preferEntries]..removeAt(index);
    speedMap.remove('${removed.address}:${removed.port}');
    if (isDeployed) needsReExport = true;
    _rebuildDeployResult();
    notifyListeners();
    if (!removed.isBuiltIn) {
      unawaited(_persistCache());
    }
  }

  void toggleActiveTls(bool tls) {
    if (activeHost == null) return;
    activeUseTls = tls;
    useTls = tls;
    _syncPortsForTls(tls);
    // 同步记住当前正在使用的 Worker 的 TLS 偏好
    final cur = activeHost!.toLowerCase();
    for (final w in currentSavedAccount?.workers ?? const <CfWorkerItem>[]) {
      final match = cur == w.workersDevHost.toLowerCase() ||
          w.customDomains.any((d) => d.toLowerCase() == cur);
      if (match) {
        workerPrefs[w.scriptName] = {
          'domainMode': cur == w.workersDevHost.toLowerCase() ? 'workersDev' : 'custom',
          'useTls': tls,
        };
        break;
      }
    }
    healthResult = null;
    speedMap = {};
    needsReExport = true;
    _rebuildDeployResult();
    notifyListeners();
    unawaited(_persistCache());
  }

  void _syncPortsForTls(bool tls) {
    final targetPort = tls ? 443 : 80;
    final oldDefault = tls ? 80 : 443;
    preferEntries = [
      for (final e in preferEntries)
        e.port == oldDefault && e.supportedPorts.contains(targetPort)
            ? PreferEntry(
                address: e.address,
                port: targetPort,
                remark: e.remark,
                isBuiltIn: e.isBuiltIn,
                remarkEn: e.remarkEn,
                cloudRttMs: e.cloudRttMs,
                cloudRegion: e.cloudRegion,
                source: e.source,
                supportedPorts: e.supportedPorts,
              )
            : e,
    ];
    if (starUnlocked && cachedCloudNodes.isNotEmpty) {
      _replaceCloudEntries(cachedCloudNodes);
    }
  }

  void _rebuildDeployResult() {
    if (activeHost == null || activeUuid == null) return;
    deployResult = generateNodesFromEntries(
      host: activeHost!,
      userUuid: activeUuid!,
      entries: preferEntries,
      useTls: activeUseTls,
    );
  }

  Future<bool> deploy() async {
    final acc = currentSavedAccount;
    if (acc == null) {
      deployError = s.t('请先添加你的 Cloudflare 账号', 'Please connect a Cloudflare account first');
      notifyListeners();
      return false;
    }

    final cleanName = (editingWorkerName ?? scriptName).trim().toLowerCase();
    final nameReg = RegExp(r'^[a-z0-9][a-z0-9\-]{0,62}$');
    if (!nameReg.hasMatch(cleanName)) {
      deployError = s.t(
        'Worker 名称只能包含小写字母、数字和连字符(-)，且以字母或数字开头',
        'Worker name must use lowercase letters, digits or hyphens (-)',
      );
      notifyListeners();
      return false;
    }
    if (userUuid.trim().isEmpty) {
      userUuid = generateUuidV4();
    }

    isDeploying = true;
    deployError = null;
    notifyListeners();

    try {
      final jsCode = await rootBundle.loadString('assets/worker_template.js');
      final finalHost = await _api.deployAndBind(
        apiToken: acc.apiToken,
        accountId: acc.accountId,
        scriptName: cleanName,
        jsCode: jsCode,
        userUuid: userUuid.trim().toLowerCase(),
        proxyIp: effectiveProxyIp,
        isCustomDomain: domainMode == DomainMode.custom,
        zoneId: currentZone?.id ?? '',
        customHostname: customHostnamePreview.toLowerCase(),
        existingSubdomain: acc.workersSubdomain,
      );

      activeHost = finalHost;
      activeUuid = userUuid.trim().toLowerCase();
      activeUseTls = useTls;
      workerPrefs[cleanName] = {
        'domainMode': domainMode == DomainMode.custom ? 'custom' : 'workersDev',
        'useTls': useTls,
      };
      _syncPortsForTls(useTls);
      healthResult = null;
      speedMap = {};
      _rebuildDeployResult();
      showWorkerEditor = false;
      editingWorkerName = null;
      await _persistCache();
      unawaited(refreshAccountWorkers(accountId: acc.accountId, silent: true));
      return true;
    } catch (e) {
      deployError = s.t('部署失败：$e', 'Deployment failed: $e');
      return false;
    } finally {
      isDeploying = false;
      notifyListeners();
    }
  }

  Future<void> checkHealth() async {
    final host = activeHost;
    if (host == null || isCheckingHealth) return;
    isCheckingHealth = true;
    notifyListeners();
    try {
      healthResult = await _tester.checkWorkerHealth(
        host: host,
        preferText: preferText,
        useTls: activeUseTls,
      );
    } finally {
      isCheckingHealth = false;
      notifyListeners();
    }
  }

  Future<void> runSpeedtest() async {
    final host = activeHost;
    final uid = activeUuid;
    if (host == null || uid == null || isSpeedTesting) return;
    isSpeedTesting = true;
    notifyListeners();
    try {
      final list = await _tester.speedtestNodes(
        host: host,
        userUuid: uid,
        preferText: preferText,
        useTls: activeUseTls,
      );
      speedMap = {for (final item in list) item.key: item};

      // 测速完成后自动按「可用优先 + 延迟从低到高」重排节点列表！
      preferEntries = [...preferEntries]..sort((a, b) {
          final sa = speedMap['${a.address}:${a.port}'];
          final sb = speedMap['${b.address}:${b.port}'];
          final okA = sa?.ok == true;
          final okB = sb?.ok == true;
          if (okA != okB) return okA ? -1 : 1;
          if (okA && okB) {
            return (sa!.latencyMs ?? 99999).compareTo(sb!.latencyMs ?? 99999);
          }
          return 0;
        });
      _rebuildDeployResult();
    } finally {
      isSpeedTesting = false;
      notifyListeners();
    }
  }

  Future<String> saveClashYamlFile() async {
    final res = exportResult;
    if (res == null) throw StateError('尚未生成节点');
    final path = await saveTextFile('mistport-${res.host}.yaml', res.clashYaml);
    markExported();
    return path;
  }
}
