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
                            title: en ? 'Open API Tokens' : '进入 API 令牌页面',
                            lines: en
                                ? const [
                                    'Sign in to Cloudflare Dashboard (dash.cloudflare.com).',
                                    'Click your Avatar at the top-right → Profile / Settings.',
                                    'Select "API Tokens" on the left sidebar → click "Create Token".',
                                  ]
                                : const [
                                    '浏览器登录 Cloudflare 官网后台（dash.cloudflare.com）。',
                                    '点击页面右上角你的「头像」图标 → 在下拉菜单中选择「设置（Profile / Settings）」。',
                                    '在左侧菜单点击「API 令牌（API Tokens）」→ 点击蓝色按钮「创建令牌（Create Token）」。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '02',
                            title: en
                                ? 'Choose "Edit Cloudflare Workers"'
                                : '选择「编辑 Cloudflare Workers」模板',
                            lines: en
                                ? const [
                                    'Find the "Edit Cloudflare Workers" template.',
                                    'Click "Use template" on the right.',
                                    'Keep all pre-selected Workers permissions untouched.',
                                  ]
                                : const [
                                    '在模板列表中找到「编辑 Cloudflare Workers（Edit Cloudflare Workers）」。',
                                    '点击该行最右侧的「使用模板（Use template）」按钮。',
                                    '此时权限项已自动勾选好 Workers 脚本编辑与账户读取，无需手动修改权限列表。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '03',
                            title: en
                                ? 'Set Account Resources'
                                : '配置「账户策略（Account Resources）」',
                            lines: en
                                ? const [
                                    'Scroll to "Account Resources".',
                                    'Keep "Include", then pick your own account name (or "All accounts").',
                                  ]
                                : const [
                                    '向下滚动找到「编辑 账户 策略」卡片。',
                                    '保持左侧为「包括」，点击右侧下拉框，选择你自己的账户名称（例如 xxx@gmail.com\'s Account），或选「所有账户」。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '04',
                            title: en
                                ? 'Set Zone Resources (Important!)'
                                : '配置「区域策略（Zone Resources）」——避坑重点！',
                            accentColor: warnColor,
                            lines: en
                                ? const [
                                    'In Cloudflare, a "Zone" means a custom domain managed in your account.',
                                    'If you own a custom domain: pick "Specific zone" → select your domain, or pick "All zones".',
                                    'If you have NO domain (using free workers.dev): switch from "Specific zone" to "All zones" (or click the red trash icon to remove Zone policy), otherwise the red error box blocks creation.',
                                  ]
                                : const [
                                    'Cloudflare 中的「区域（Zone）」指的就是你托管在 CF 上的自定义域名。',
                                    '情况 A（你有自己的域名，打算绑自定义域名）：选「特定区域」并在右侧选你的域名，或直接选「所有区域」。',
                                    '情况 B（你没有域名，只用免费 workers.dev）：不要停留在「特定区域」（否则下方会报红框提示无法提交），请直接下拉改成「所有区域」，或点该卡片右上角红色垃圾桶删掉区域策略。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _GuideCard(
                            step: '05',
                            title: en ? 'Create & Copy Your Token' : '生成并复制 Token',
                            lines: en
                                ? const [
                                    'Scroll to the bottom and click "Continue to summary".',
                                    'Click "Create Token".',
                                    'Copy the token string (shown only once), return to MistPort, paste it, and tap "Load Account & Zones".',
                                  ]
                                : const [
                                    '拉到页面最底部，点击「继续以显示摘要（Continue to summary）」。',
                                    '点击「创建令牌（Create Token）」。',
                                    '复制页面上出现的那一长串令牌文字（只显示一次），返回 MistPort 粘贴到输入框，点击「读取账号与域名」即可！',
                                  ],
                          ),
                          const SizedBox(height: 18),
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
