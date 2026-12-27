import 'package:material_ui/material_ui.dart';

import '../icons/app_icons.dart';

import '../../l10n/app_strings.dart';
import '../theme/mist_theme.dart';

/// 宽敞舒适的 Cloudflare API Token 详细步骤指南页（完整中英双语）。
class TokenGuidePage extends StatelessWidget {
  const TokenGuidePage({super.key, required this.s});

  final S s;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
    final warnColor = isDark ? MistPalette.warnDark : MistPalette.warnLight;
    final en = s.isEn;

    return MistBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Row(
                      children: [
                        GlassIconButton(
                          icon: AppIcons.back,
                          tooltip: s.t('返回', 'Back'),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.t('Cloudflare Token 详细申请教程', 'How to Create a Cloudflare API Token'),
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GlassCard(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                Icon(AppIcons.verified, color: okColor, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    en
                                        ? 'Least-privilege rule: only grant "Edit Cloudflare Workers". Never use your Global API Key. Your token talks directly to api.cloudflare.com locally.'
                                        : '最小权限原则：只给「编辑 Cloudflare Workers」权限，绝不要使用全局 Global API Key。Token 仅在本地直连官方 API，不经过任何第三方服务器。',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          height: 1.55,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _GuideCard(
                            step: '01',
                            title: en
                                ? 'Sign In & Switch Language (Optional)'
                                : '登录后台并切换为中文界面',
                            lines: en
                                ? const [
                                    'Sign in to Cloudflare Dashboard (dash.cloudflare.com).',
                                    'Click your Avatar at the top-right → Settings / Profile.',
                                    'Under the "General" tab, you can switch the interface language to Chinese (or your preferred language) for easier setup.',
                                  ]
                                : const [
                                    '浏览器登录 Cloudflare 官网后台（dash.cloudflare.com）。',
                                    '点击页面右上角你的「头像」图标 → 点击「设置（Settings）」。',
                                    '在「General（常规）」界面中可以将语言调整为「简体中文」，后续步骤全部都是中文，更加直观。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '02',
                            title: en
                                ? 'Open API Credentials → API Tokens'
                                : '进入「API 凭据」→「API 令牌」',
                            lines: en
                                ? const [
                                    'In the left sidebar, find "API Credentials" and expand the dropdown.',
                                    'Select "API Tokens" → click the blue "Create Token" button.',
                                  ]
                                : const [
                                    '在左侧菜单找到「API 凭据（API Credentials）」，点击展开下拉列表，选中「API 令牌（API Tokens）」。',
                                    '点击蓝色按钮「创建令牌（Create Token）」。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '03',
                            title: en
                                ? 'Name Token & Select "Edit Cloudflare Workers"'
                                : '填写令牌名称并选择「编辑 Cloudflare Workers」策略',
                            lines: en
                                ? const [
                                    'Enter any Token Name you like (e.g. "MistPort").',
                                    'In the "Policy" list below, directly select "Edit Cloudflare Workers" (no separate template button is needed in the new dashboard).',
                                    '(Optional, recommended) To view the 100k daily quota ring & per-worker traffic charts in Console, also add read-only Account permission: "Account Analytics → Read".',
                                  ]
                                : const [
                                    '在顶部的「令牌名称」中随便填写一个方便识别的名字（例如 MistPort）。',
                                    '在下方「策略」列表中直接点选「编辑 Cloudflare Workers」（新版后台已取消老版“使用模板”按钮，直接选该策略即可）。',
                                    '（可选推荐）如需在工作台实时查看每日 10 万额度圆环与各节点流量面板，顺手在账户权限里补加一条只读权限：「账户分析（Account Analytics）→ 读取」。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '04',
                            title: en
                                ? 'Configure Zone, Account & User Policies (Important!)'
                                : '配置区域、账户与用户策略——避坑重点！',
                            accentColor: warnColor,
                            lines: en
                                ? const [
                                    'Account Resources: keep "Include" and select your account (or "All accounts").',
                                    'Zone Resources ("Zone" = custom domain): if you own a domain, choose "Specific zone" → your domain (or "All zones"). If you have NO domain and only use free workers.dev, switch to "All zones" (or delete the Zone policy card) so the red error box does not block creation.',
                                    'User policy (if shown), Token TTL ("No expiration"), and IP filtering can stay at their default values.',
                                  ]
                                : const [
                                    '账户策略（Account）：保持「包括」，选择你自己的账户名称或「所有账户」。',
                                    '区域策略（Zone，即托管域名）：有自己的域名可选「特定区域」→ 你的域名，或直接选「所有区域」；如果没有域名、只用免费 workers.dev，请务必改成「所有区域」（或删掉区域策略），不要停留在空的「特定区域」否则会报红框无法提交。',
                                    '用户策略（如页面出现）保持默认即可；令牌过期时间默认「无过期时间」，客户端 IP 过滤留空即可。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '05',
                            title: en ? 'Create & Copy Your Token' : '生成并复制 Token',
                            lines: en
                                ? const [
                                    'Scroll to the bottom and click "Continue to summary" → "Create Token".',
                                    'Copy the token string (shown only once), return to MistPort, paste it, and tap "Add Account".',
                                  ]
                                : const [
                                    '拉到页面最底部，点击右下角蓝色按钮「继续以显示摘要」→ 点击「创建令牌」。',
                                    '立刻复制页面上出现的那一长串令牌文字（只显示一次），返回 MistPort 粘贴到输入框并连接即可！',
                                  ],
                          ),
                          const SizedBox(height: 14),
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(AppIcons.tip, color: okColor, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        en
                                            ? 'Tip for Brand-New Cloudflare Accounts'
                                            : '新注册 Cloudflare 账号的初始化说明',
                                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  en
                                      ? 'Brand-new Cloudflare accounts normally need to visit "Compute → Workers & Pages" in the left sidebar once to initialize their workers.dev subdomain. MistPort already includes automatic initialization — no manual step is needed unless the app explicitly prompts you to initialize manually.'
                                      : '全新注册的 Cloudflare 账号通常需要在控制台左侧点开一次「计算 → Workers 和 Pages」以完成初始化；不过本软件已经为你内置了自动初始化功能，平时无需担心，只有遇到弹窗明确提示需要初始化时，再去后台点开一次该界面即可。',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                        height: 1.55,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  en ? 'Free Tier & Billing FAQ' : '关于免费额度的常见疑问',
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  en
                                      ? 'On the Workers Free plan (\$0/mo), exceeding 100,000 requests/day simply pauses the worker until UTC 00:00 reset — your card will never be charged automatically, and Cloudflare Workers charges \$0 for bandwidth.'
                                      : '只要你的 Workers 套餐处于 Free（\$0/月），每日 10 万次请求用完后只会暂停响应、次日早 8:00 自动重置，绝不会自动扣你的信用卡；且 Cloudflare Workers 不收流量（GB）费用。',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                        height: 1.55,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.step,
    required this.title,
    required this.lines,
    this.accentColor,
  });

  final String step;
  final String title;
  final List<String> lines;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final badgeColor = accentColor ?? cs.secondary;
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'STEP $step',
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 7),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Container(
                    width: 4.5,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lines[i],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                          height: 1.55,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
