import 'dart:ui' show PlatformDispatcher;

/// MistPort 中英文双语字典（默认跟随系统语言，支持三档切换：跟随系统 / 中文 / English）。
enum AppLang { system, zh, en }

class S {
  S(this.lang)
      : isEn = switch (lang) {
          AppLang.en => true,
          AppLang.zh => false,
          AppLang.system =>
            !PlatformDispatcher.instance.locale.languageCode.toLowerCase().startsWith('zh'),
        };

  final AppLang lang;
  final bool isEn;

  String t(String zh, String en) => isEn ? en : zh;

  /// 内置精选节点名称双语映射（用户自定义节点保持原名）。
  String displayRemark(String raw) {
    if (!isEn) return raw;
    return switch (raw) {
      '公益优选-默认' => 'Community Edge · Default',
      '精选-新加坡' => 'Curated · Singapore',
      '精选-美西' => 'Curated · US West',
      '精选-日本' => 'Curated · Japan',
      '精选-香港' => 'Curated · Hong Kong',
      '公益优选-备用' => 'Community Edge · Backup',
      '公益优选-EU' => 'Community Edge · Europe',
      '直连默认' => 'Direct Default',
      _ => raw,
    };
  }

  /// 内置/云端精选节点优雅副标题（不暴露源 IP/域名）。
  String builtInSubtitle({
    required bool useTls,
    int? cloudRttMs,
    String? cloudRegion,
  }) {
    final proto = useTls ? '443 TLS' : '80 HTTP';
    if (cloudRttMs != null) {
      final reg = (cloudRegion != null && cloudRegion.isNotEmpty) ? cloudRegion : t('参考', 'Ref');
      return t('云端优选 · $reg $cloudRttMs ms', 'Cloud Pick · Ref $cloudRttMs ms');
    }
    return t('Cloudflare 优选线路 · $proto', 'Curated Cloudflare Route · $proto');
  }

  /// 测速状态文案双语化。
  String displaySpeedDetail(String detail) {
    if (!isEn) return detail;
    return switch (detail) {
      '连接超时' => 'Timed out',
      '连接失败' => 'Failed',
      'DNS 解析失败' => 'DNS error',
      'DNS 无结果' => 'No DNS',
      '无有效响应' => 'No response',
      '连通 Google (204)' => 'Google OK',
      _ => detail,
    };
  }

  // 导航与顶栏
  String get subtitle => t('雾港 · 边缘节点工作台', 'Edge Node Workbench');
  String get tabNodes => t('节点', 'Nodes');
  String get tabDeploy => t('工作台', 'Console');
  String get tabExport => t('导出', 'Export');
  String get tipNotice => t('公告与反馈', 'Notice & Feedback');
  String get tipStar => t('Star 进阶解锁', 'Star Perks');
  String get tipAppearance => t('外观与语言', 'Appearance & Language');

  // 外观与语言弹层
  String get appearanceTitle => t('外观与语言', 'Appearance & Language');
  String get brightnessLabel => t('外观模式', 'Theme Mode');
  String get modeLight => t('浅色', 'Light');
  String get modeDark => t('深色', 'Dark');
  String get modeSystem => t('跟随系统', 'System');
  String get paletteLabel => t('主题配色', 'Color Palette');
  String get languageLabel => t('界面语言', 'Language');
  String get langSystem => t('跟随系统', 'System');

  // 节点页
  String get notDeployedTitle => t('尚未配置边缘节点', 'No Edge Node Yet');
  String get notDeployedSub =>
      t('用自己的 Cloudflare 免费部署，零服务器费用', 'Deploy on your own Cloudflare Workers for free');
  String get goDeployBtn => t('去部署或导入节点', 'Deploy or Import Node');
  String get fastestLatency => t('最快延迟', 'Best Latency');
  String get workerStatus => t('Worker 状态', 'Worker Status');
  String get unchecked => t('未检测', 'Unchecked');
  String get abnormal => t('异常', 'Error');
  String get checking => t('检测中', 'Checking');
  String get check200 => t('检测 200 OK', 'Check 200 OK');
  String get preferNodes => t('优选节点', 'Edge Routes');
  String get addNodeTip => t('手动添加优选 IP / 域名', 'Add Custom IP / Domain');
  String get curatedUnlocked => t('刷新优选', 'Refresh Routes');
  String get curatedLocked => t('云端优选', 'Cloud Routes');
  String get speedtest => t('并发测速', 'Speed Test');
  String get speedtesting => t('测速中...', 'Testing...');
  String get emptyNodes =>
      t('暂无优选节点，点右上角「+」或上方「刷新优选」获取最新路线。', 'No routes yet. Tap "+" or "Refresh Routes" to fetch.');
  String get refreshHint => t(
        '云端每小时自动测速更新；感觉节点变慢时点「刷新优选」，更新后记得重新导出到客户端生效',
        'Updated hourly on cloud. Tap "Refresh Routes" if slow, then re-export to your proxy client.',
      );
  String get reExportBanner => t(
        '节点列表已变更，请重新导出到 Clash / 客户端后生效',
        'Routes changed — re-export to your proxy client to apply.',
      );
  String get goReExport => t('去导出', 'Export');
  String get fastestBadge => t('最快推荐', 'Fastest');
  String get copyVless => t('复制该条 VLESS', 'Copy VLESS URI');
  String get remove => t('移除', 'Remove');

  // 部署与多账号节点管理页
  String get cfAccountsTitle => t('Cloudflare 账号', 'Cloudflare Accounts');
  String get addAccountBtn => t('添加账号', 'Add Account');
  String get addAccountTitle => t('添加 Cloudflare 账号', 'Connect Cloudflare Account');
  String get addAccountSub => t(
        'Token 仅保存在本机应用私有目录，绝不上传第三方服务器；支持添加多个账号分类管理（同账号自动去重）。',
        'Token is stored locally on your device only. Add multiple accounts to manage separately.',
      );
  String get connectAccountBtn => t('连接并读取账号节点', 'Connect & Load Workers');
  String get removeAccountBtn => t('移除本机账号', 'Remove Locally');
  String get removeAccountConfirmTitle => t('移除本机保存的账号？', 'Remove Saved Account?');
  String removeAccountConfirmBody(String name) => t(
        '仅会从本机清除「$name」的 API Token 缓存，不会删除你 Cloudflare 账号里的任何 Worker。',
        'Only removes the saved API Token for "$name" from this device. Your Cloudflare Workers remain intact.',
      );
  String get myWorkersTitle => t('MistPort 节点', 'Workers');
  String get newWorkerBtn => t('新建', 'New');
  String get createFirstWorkerBtn => t('新建第一个节点 Worker', 'Create Your First Worker');
  String get loadingWorkers => t('正在读取账号下的 MistPort 节点...', 'Loading MistPort workers...');
  String get emptyWorkersTitle => t('当前账号还没有部署任何节点', 'No MistPort Workers Yet');
  String get emptyWorkersSub => t(
        '点击下方按钮即可一键新建并部署你的专属边缘节点（账号内其他用途的 Worker 已自动隐藏保护）。',
        'Create your first edge Worker below. Non-MistPort workers in this account are automatically hidden.',
      );
  String get workerInUse => t('使用中', 'Active');
  String get useThisWorker => t('使用', 'Use');
  String get editWorkerTip => t('修改配置', 'Edit');
  String get deleteWorkerTip => t('删除 Worker', 'Delete');
  String get deleteWorkerConfirmTitle => t('确认删除此 Worker？', 'Delete This Worker?');
  String deleteWorkerConfirmBody(String name) => t(
        '将从 Cloudflare 永久删除 Worker「$name」，删除后依赖它的客户端配置将失效，确定继续吗？',
        'Permanently deletes "$name" from Cloudflare. Existing proxy configs pointing to it will stop working.',
      );
  String get backToWorkers => t('返回节点列表', 'Back to Workers');
  String get createWorkerHeader => t('新建节点 Worker', 'Create New Worker');
  String editWorkerHeader(String name) => t('修改节点 · $name', 'Edit Worker · $name');
  String get updateWorkerNow => t('保存并更新 Worker', 'Update Worker');
  String get workerNameReadOnlyHelp => t(
        'Cloudflare 不支持直接重命名 Worker；如需改名请新建后删除旧节点',
        'Cloudflare does not support renaming workers; create a new one if needed',
      );
  String get manualImportFooter =>
      t('没有 API Token？手动接入他人分享的节点', 'No API Token? Connect a shared node manually');
  String get manualImportNote => t(
        '仅填入域名与 UUID 即可测速和导出配置，无需 API Token（无法修改或删除远端 Worker）。',
        'Enter hostname & UUID to test and export without an API Token (read-only access).',
      );
  String get proxyOnBadge => t('反代兜底', 'ProxyIP On');
  String get proxyOffBadge => t('纯直连', 'Direct Only');
  String get deployToCf => t('一键部署到 Cloudflare', 'Deploy to Cloudflare');
  String get importExisting => t('导入已有节点', 'Import Existing');
  String get importTitle => t('导入已部署的 Worker 节点', 'Import Deployed Worker');
  String get importSub => t(
        '直接填入域名和 UUID 即可回到「节点」页管理优选路线、测速并导出 Clash。',
        'Enter your existing Worker domain and UUID to manage routes and export.',
      );
  String get nodeDomain => t('节点域名 *', 'Worker Domain *');
  String get uuidLabel => t('连接密码 (UUID) *', 'UUID *');
  String get enableTls => t('启用 443 TLS 加密', 'Enable 443 TLS');
  String get tlsSub => t(
        '自定义域名推荐开启；免费 workers.dev 请关闭走 80 端口',
        'Recommended for custom domains; disable for free workers.dev (port 80)',
      );
  String get tlsDiffHint => t(
        '443 加密：全程伪装成标准 HTTPS，最稳抗干扰，硬件加速几乎不降速（需绑定自定义域名）。\n'
        '80 未加密：明文 WebSocket（访问 HTTPS 网站内层仍加密），专为免费 workers.dev 绕过 SNI 阻断设计，但部分严格 Wi-Fi 可能干扰。',
        '443 TLS: Disguised as standard HTTPS, most resilient with negligible speed overhead (requires custom domain).\n'
        '80 HTTP: Plain WebSocket (inner HTTPS sites remain encrypted), designed for free workers.dev to bypass SNI blocking.',
      );
  String get importBtn => t('接入节点并回到工作台', 'Connect & Open Workbench');
  String get tokenGuideBanner => t(
        '新手必看：5 步申请 Cloudflare API Token 详细教程',
        'Guide: 5 Steps to Create a Minimal Cloudflare API Token',
      );
  String get step1Connect => t('1. 连接 Cloudflare 账号', '1. Connect Cloudflare Account');
  String get tokenHint => t('粘贴你申请的最小权限 Workers Token', 'Paste your Cloudflare Workers API Token');
  String get accountIdOpt => t('Account ID（选填，通常自动识别）', 'Account ID (Optional, auto-detected)');
  String get readingAccount => t('正在读取账号与域名...', 'Inspecting account...');
  String get readAccount => t('读取账号与域名', 'Load Account & Zones');
  String get step2Params => t('2. 部署参数与域名绑定', '2. Worker & Domain Settings');
  String get cfAccount => t('Cloudflare 账户', 'Cloudflare Account');
  String get workerName => t('Worker 名称 *', 'Worker Name *');
  String get workerNameHelp =>
      t('小写字母、数字或连字符(-)，例如 edge', 'Lowercase letters, digits or hyphens, e.g. edge');
  String get customDomainMode => t('自定义域名 (最稳)', 'Custom Domain (Best)');
  String get customDomainGuideLink =>
      t('如何把新域名接入 Cloudflare？查看 3 步前置教程', 'How to onboard a domain to Cloudflare? 3-step guide');
  String get noZonesTitle =>
      t('当前账号下暂无已生效的托管域名', 'No active Cloudflare domains detected');
  String get noZonesSub => t(
        '查看 3 步教程把域名改 NS 接入 Cloudflare，或切到右侧免费 workers.dev',
        'View the 3-step NS setup guide, or switch to free workers.dev',
      );
  String get freeWorkersMode => t('免费 workers.dev', 'Free workers.dev');
  String get subPrefix => t('子域名前缀', 'Subdomain');
  String get rootZone => t('托管根域名', 'Root Zone');
  String get proxyFallbackTitle =>
      t('启用反代兜底 (ProxyIP)', 'Enable Fallback ProxyIP');
  String get proxyFallbackSub => t(
        '开启后可打开同套 Cloudflare 的网站；看 YouTube/Google 仍优先直连不降速',
        'Unblocks sites hosted behind Cloudflare; YouTube/Google stay direct',
      );
  String get proxyBuiltInMode => t('内置公益兜底', 'Built-in Pool');
  String get proxyCustomMode => t('自定义填写', 'Custom');
  String get proxyBuiltInHint => t(
        '已内置 4 组多地区公益反代池，单组失效时 Worker 自动按序切换下一组，无需手动填写。',
        'Uses 4 multi-region community fallback pools with automatic failover inside your Worker.',
      );
  String get proxyIpLabel => t('自定义 ProxyIP 地址', 'Custom ProxyIP Address');
  String get proxyIpHint => t('例如 host1,host2（支持逗号分隔多条）', 'e.g. host1,host2 (comma-separated)');
  String get proxyCustomHelper => t(
        '支持填入 1 条或多条（逗号分隔）IP / 域名，按顺序自动回落切换',
        'Enter one or more comma-separated IPs/domains for automatic failover',
      );
  String get deploying => t('正在部署到 Cloudflare...', 'Deploying Worker...');
  String get deployNow => t('一键部署 Worker', 'Deploy Worker');

  // 导出页
  String get exportEmptyTitle => t('还没有可导出的节点配置', 'Nothing to Export Yet');
  String get exportEmptySub => t(
        '先在「部署」页部署或导入你的 Cloudflare 节点，即可在此一键导出到 Clash / v2rayN。',
        'Deploy or import a Worker node first to generate Clash / VLESS configs.',
      );
  String get goDeployTab => t('前往部署页', 'Go to Deploy');
  String exportReady(int n) => t('准备导出 $n 个优选节点', 'Ready to export $n routes');
  String get onlyAvailableTitle => t('仅导出测速可用的节点', 'Export reachable routes only');
  String onlyAvailableSub(int ok) => t(
        '自动剔除超时死节点（保留 $ok 个可用节点并按延迟排序）',
        'Exclude timed-out routes (keep $ok sorted by latency)',
      );
  String get saveYaml => t('保存 clash.yaml 配置文件', 'Save clash.yaml');
  String get copyYaml => t('复制 Clash YAML', 'Copy Clash YAML');
  String get copyAllVless => t('复制全部 VLESS', 'Copy All VLESS');
  String get yamlPreview => t('Clash Meta / Clash Verge Rev 配置预览', 'Clash Meta / Mihomo YAML Preview');

  // 添加节点弹窗
  String get addNodeTitle => t('添加优选节点', 'Add Custom Edge Route');
  String get addNodeSub =>
      t('填入你自己的 Cloudflare 优选 IP 或域名，立即加入列表。', 'Enter your own Cloudflare preferred IP or domain.');
  String get addrLabel => t('优选 IP 或域名 *', 'Preferred IP or Domain *');
  String get portLabel => t('端口', 'Port');
  String get remarkLabel => t('节点备注（选填）', 'Remark (Optional)');
  String get cancel => t('取消', 'Cancel');
  String get confirmAdd => t('添加到列表', 'Add Route');

  // 优选节点帮助说明
  String get preferHelpTip => t('什么是优选节点？', 'What are Preferred Edge Routes?');
  String get preferHelpTitle => t('关于「优选节点」', 'About Preferred Edge Routes');
  String get preferHelpBody => t(
        '优选节点决定了你的流量先经过哪个 Cloudflare 边缘入口，选得好能大幅提升晚高峰速度。\n\n'
        '• 如果你自己有好用的优选 IP 或域名：点击右上角「+」按钮直接填写即可，App 会帮你并发测速并写入配置。\n\n'
        '• 如果你不知道节点从哪来：完全不用操心！默认已内置一条免费公益起步线路；点击下方「云端优选 / 刷新优选」后，我们还会为你持续准备云端实测筛选的多地区优质节点。',
        'Preferred edge routes choose which Cloudflare entry IP your traffic uses — picking a fast one greatly boosts speed.\n\n'
        '• Have your own preferred IPs/domains? Tap "+" at the top-right to add them directly.\n\n'
        '• Not sure where to find nodes? No worries! A free starter route is built in, and tapping "Cloud Routes" fetches regularly verified multi-region routes prepared for you.',
      );

  // 公告与 Star
  String get noticeTitle => t('欢迎使用 MistPort 雾港', 'Welcome to MistPort');
  List<String> get noticeItems => isEn
      ? const [
          'Runs purely locally and connects directly to api.cloudflare.com — zero third-party relay.',
          'Includes a default community edge route, custom IP management, and free local speed testing.',
          'Star our GitHub repo to unlock the live cloud-verified multi-region edge route pool.',
          'Not sure how to use MistPort? Read the full README guide on our GitHub repository first.',
          'Found a bug or have an idea? Open an Issue on GitHub anytime.',
        ]
      : const [
          '纯本地直连 Cloudflare 官方 API，零第三方服务器，不收集任何 Token。',
          '内置默认高速优选线路，免费开放手动管理优选 IP 与本机端到端并发测速。',
          '前往 GitHub 点一颗免费 Star，即可解锁持续更新的「云端多地区精选优选节点库」。',
          '如果还不清楚怎么使用本软件，建议先去 GitHub 主页阅读完整的 README 图文说明。',
          '遇到任何问题或想要新功能，欢迎直接前往 GitHub 提交 Issue 反馈。',
        ];
  String get feedbackHeader => t('使用文档与问题反馈', 'Docs & Feedback');
  String get readReadme => t('阅读 README', 'Read README');
  String get checkUpdateBtn => t('检查更新', 'Check Update');
  String get checkingUpdate => t('检查中...', 'Checking...');
  String get downloadUpdateBtn => t('前往下载新版本', 'Download Update');
  String get openReleasesBtn => t('打开 Releases 页', 'Open Releases');
  String get openIssues => t('GitHub 提 Issue', 'GitHub Issues');
  String get giveStar => t('支持一颗 Star', 'Star on GitHub');
  String get starModalBtn => t('去 GitHub 点 Star 并立即解锁', 'Star on GitHub & Unlock');
  String get starAlreadyBtn => t('已经点过啦，直接解锁', 'Already Starred, Unlock');
  String get starLaterBtn => t('暂不解锁，先用默认节点', 'Maybe Later');

  // 云端 Star 真验证（GitHub Device Flow）
  String get starGetCodeBtn => t('连接 GitHub 验证 Star', 'Verify Star via GitHub');
  String get starGettingCode => t('正在获取授权码...', 'Requesting code...');
  String get starCodeHint => t(
        '1. 点下方按钮会自动复制授权码并打开 GitHub，输入授权码完成登录授权\n2. 顺手给仓库点亮一颗免费 Star\n3. 回到这里点「我已授权并点 Star，立即验证」即可解锁',
        '1. Tap the button below to copy the code and open GitHub, then authorize\n2. Star our repository\n3. Return here and tap "Verify Star & Unlock"',
      );
  String starScopeNoticeFor(String? scope) {
    final lower = (scope ?? '').toLowerCase();
    if (lower.contains('repo')) {
      return t(
        'GitHub 授权范围包含公开仓库读写权限（由 GitHub 接口要求），MistPort 仅查询是否已 Star，不会修改任何仓库。',
        'GitHub scope includes public repo read/write (required by GitHub API); MistPort only checks Star status and never modifies repos.',
      );
    }
    return t(
      '仅读取你的 GitHub 公开资料与是否 Star，不会修改任何仓库。',
      'Read-only check of your public GitHub profile and Star status; never modifies repos.',
    );
  }
  String get starPollingHint => t(
        '正在自动检测授权与 Star 状态，完成点星后会自动解锁...',
        'Auto-checking authorization & Star status...',
      );
  String get starLifetimeNotice => t(
        '授权一次长期有效，无需重复授权；仅在 GitHub 撤销授权或清除数据后需重新验证。',
        'Authorize once for long-term access; re-verification is only needed if revoked on GitHub or app data is cleared.',
      );
  String get starRateLimitedMsg => t(
        '请求过于频繁，请稍等片刻后再试。',
        'Too many requests. Please wait a moment and try again.',
      );
  String get starPollTimeoutWithSessionMsg => t(
        '自动检测已暂停，点亮仓库 Star 后点击下方按钮重新验证即可（无需重新授权）。',
        'Auto-check paused. Star the repo and tap Verify below (no re-authorization needed).',
      );
  String get starOpenAuthBtn => t('复制授权码并打开 GitHub', 'Copy Code & Open GitHub');
  String get starOpenRepoBtn => t('去仓库点亮 Star', 'Open Repo to Star');
  String get starVerifyNowBtn => t('我已授权并点 Star，立即验证', 'Verify Star & Unlock');
  String get starVerifying => t('正在校验 Star 状态...', 'Verifying Star...');
  String get starPendingMsg => t('尚未完成 GitHub 授权，请先在浏览器输入授权码并确认。', 'Authorization pending. Please confirm in your browser first.');
  String get starNotYetMsg => t('已连接你的 GitHub 账号，但还未检测到仓库 Star，点亮后再点一次验证即可！', 'GitHub connected, but Star not detected yet. Please star the repo and retry!');
  String get syncingCloud => t('刷新中...', 'Refreshing...');
  String get syncCloudLabel => t('刷新优选', 'Refresh Routes');
}
