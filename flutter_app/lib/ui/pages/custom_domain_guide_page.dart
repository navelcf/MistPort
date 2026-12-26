import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../icons/app_icons.dart';
import '../theme/mist_theme.dart';

/// 自定义域名接入 Cloudflare 的 3 步前置指南页（与 TokenGuidePage 统一视觉风格，中英双语）。
class CustomDomainGuidePage extends StatelessWidget {
  const CustomDomainGuidePage({super.key, required this.s});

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
                            s.t('自定义域名接入前置教程', 'Custom Domain Setup Guide'),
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
                                        ? 'No manual DNS records or SSL setup required! Just onboard your domain to Cloudflare (Active status), and MistPort binds the subdomain with automatic 443 TLS.'
                                        : '无需手动配 DNS 解析，也不用自己申请 SSL 证书！只要把你的域名接入 Cloudflare 并显示「有效（Active）」，剩下的子域名绑定与 443 TLS 证书全部由 MistPort 一键完成。',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          height: 1.55,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _DomainStepCard(
                            step: '01',
                            title: en ? 'Add your domain to Cloudflare (Free)' : '在 Cloudflare 添加你的域名（免费）',
                            lines: en
                                ? const [
                                    'Sign in to Cloudflare Dashboard (dash.cloudflare.com) and click "+" → "Connect a domain".',
                                    'Enter your root domain (e.g. example.com) and select the Free (\$0) plan.',
                                    'Cloudflare will give you 2 Nameserver (NS) addresses (e.g. ada.ns.cloudflare.com).',
                                    'Tip: If you bought the domain directly on Cloudflare Registrar, it is already Active — skip to Step 03.',
                                  ]
                                : const [
                                    '登录 Cloudflare 控制台（dash.cloudflare.com），点右上角「+」→「连接域 / 添加域」。',
                                    '输入你购买的根域名（例如 example.com），套餐选择最底部的 Free（\$0 免费计划）。',
                                    '继续下一步后，页面会分配给你 2 条名称服务器（NS）地址（形如 xxx.ns.cloudflare.com）。',
                                    '小提示：如果你是直接在 Cloudflare 注册购买的域名，自动就是有效状态，可直接跳到第 03 步。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _DomainStepCard(
                            step: '02',
                            title: en ? 'Update Nameservers at your registrar' : '去域名购买商修改 DNS 服务器（NS）',
                            lines: en
                                ? const [
                                    'Open your domain registrar (Namecheap, Porkbun, Spaceship, Aliyun, Tencent Cloud, etc.).',
                                    'Find "DNS Servers / Custom Nameservers" for this domain.',
                                    'Replace the default NS entries with the 2 Cloudflare NS addresses and save.',
                                    'Wait 5–15 minutes until Cloudflare marks your domain as "Active" (you will also get an email).',
                                  ]
                                : const [
                                    '打开你买域名的平台（阿里云、腾讯云、Namecheap、Porkbun、Spaceship 等）。',
                                    '进入该域名管理页，找到「修改 DNS 服务器 / Nameservers」。',
                                    '把原来的默认 DNS 服务器全部替换成 Cloudflare 给你的那 2 条 NS 地址并保存。',
                                    '等待约 5~15 分钟，直到 Cloudflare 后台该域名状态变为绿色的「有效 / Active」。',
                                  ],
                          ),
                          const SizedBox(height: 12),
                          _DomainStepCard(
                            step: '03',
                            title: en ? 'Reload & one-click deploy in MistPort' : '回到 MistPort 读取域名并一键部署',
                            lines: en
                                ? const [
                                    'Make sure your API Token grants Zone Resources → "All zones from an account" (or that domain).',
                                    'Tap "Load Account & Zones" again in MistPort — your domain will appear in the dropdown.',
                                    'Pick a clean subdomain prefix (e.g. node or mp) that has no existing A/CNAME record, then tap Deploy.',
                                  ]
                                : const [
                                    '确认你的 Cloudflare API Token 在「区域资源」中选择了「账户的所有区域」（或包含该域名）。',
                                    '回到 MistPort 重新点一次「读取账号与域名」，你的根域名就会自动出现在下拉列表中。',
                                    '填一个未占用过的子域名前缀（例如 node 或 mp），点「一键部署 Worker」即可自动开启 443 TLS。',
                                  ],
                          ),
                          const SizedBox(height: 14),
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(AppIcons.tip, color: warnColor, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    en
                                        ? 'Avoid conflict: do not reuse a subdomain prefix that already has a manual A or CNAME record in Cloudflare DNS.'
                                        : '避坑提示：如果某个子域名（如 www 或已建站的二级域）在 DNS 里已有手动 A/CNAME 记录，绑定会冲突；换一个全新的前缀（如 edge、mp）即可。',
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.5,
                                      color: cs.onSurfaceVariant,
                                    ),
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

class _DomainStepCard extends StatelessWidget {
  const _DomainStepCard({
    required this.step,
    required this.title,
    required this.lines,
  });

  final String step;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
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
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  step,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: cs.primary,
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
                Text(
                  '• ',
                  style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
                Expanded(
                  child: Text(
                    lines[i],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                          height: 1.5,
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
