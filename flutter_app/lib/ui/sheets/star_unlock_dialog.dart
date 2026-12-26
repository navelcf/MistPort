import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../../data/url_opener.dart';
import '../icons/app_icons.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';

/// Star 解锁弹窗：
/// - 当 AppConfig.hubBaseUrl 已配置时：自动启用 GitHub Device Flow 真验证 Star + 拉取云端实时优选；
/// - 当 AppConfig.hubBaseUrl 留空时：使用本地内置精选库 + 优雅软解锁，开箱即用。
Future<bool> showStarUnlockDialog(
  BuildContext context, {
  required AppViewModel vm,
  String? featureName,
}) async {
  final unlocked = await showDialog<bool>(
    context: context,
    builder: (ctx) => _StarUnlockDialogBody(
      vm: vm,
      featureName: featureName,
    ),
  );
  return unlocked == true;
}

class _StarUnlockDialogBody extends StatefulWidget {
  const _StarUnlockDialogBody({
    required this.vm,
    this.featureName,
  });

  final AppViewModel vm;
  final String? featureName;

  @override
  State<_StarUnlockDialogBody> createState() => _StarUnlockDialogBodyState();
}

class _StarUnlockDialogBodyState extends State<_StarUnlockDialogBody> {
  @override
  void dispose() {
    widget.vm.stopPollingStarVerification();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    return ListenableBuilder(
      listenable: vm,
      builder: (ctx, _) {
        final cs = Theme.of(ctx).colorScheme;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final starColor = isDark ? MistPalette.starDark : MistPalette.starLight;
        final s = vm.s;
        final useRealHub = AppConfig.isHubConfigured;
        final session = vm.deviceAuth;
        final titleTarget = widget.featureName ??
            s.t('云端精选优选节点库', 'Cloud Curated Edge Routes');

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          constraints: const BoxConstraints(minWidth: 300, maxWidth: 410),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 顶部星光徽章
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          starColor.withValues(alpha: 0.24),
                          cs.primary.withValues(alpha: 0.08),
                        ],
                      ),
                      border: Border.all(
                        color: starColor.withValues(alpha: 0.35),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(AppIcons.starProject, color: starColor, size: 34),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  s.t('解锁 $titleTarget', 'Unlock $titleTarget'),
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  s.t(
                    '${AppConfig.appName} 是一款完全免费的个人开源工具，基础部署与本地并发测速均免费开放。'
                        '点亮 GitHub Star，即可获取持续筛活的云端精选优选节点库。',
                    '${AppConfig.appName} is a free open-source tool with free local deployment & speed testing. '
                        'Star our GitHub repo to unlock our live cloud curated edge route pool.',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.55,
                      ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.7),
                      width: 0.75,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PerkLine(
                        text: useRealHub
                            ? s.t(
                                '每小时自动筛活的云端多地区精选优选节点库',
                                'Hourly-verified multi-region cloud edge route pool',
                              )
                            : s.t(
                                '支持自定义多地区优选节点管理与一键导出',
                                'Manage custom multi-region routes with one-tap export',
                              ),
                      ),
                      const SizedBox(height: 5),
                      _PerkLine(
                        text: s.t(
                          '融合阿里云定时筛出的冷门 CF IP 与高可用公益优选',
                          'Combines freshly probed Cloudflare IPs & reliable community routes',
                        ),
                      ),
                      const SizedBox(height: 5),
                      _PerkLine(
                        text: s.t(
                          '搭配本机并发测速，一键筛出最适合当前运营商的路线',
                          'Pairs with free local speed tests to rank the fastest route for your ISP',
                        ),
                      ),
                    ],
                  ),
                ),

                // ── 模式 A：已配置 Hub Worker → 在线 GitHub Device Flow 验证 Star ──
                if (useRealHub) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${s.starScopeNoticeFor(session?.scope)}\n${s.starLifetimeNotice}',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontSize: 11.5,
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: 12),
                  if (session == null && vm.hubSessionToken.isEmpty) ...[
                    FilledButton.icon(
                      onPressed: vm.isRequestingDeviceCode
                          ? null
                          : vm.startGitHubDeviceAuth,
                      icon: vm.isRequestingDeviceCode
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: cs.onPrimary,
                              ),
                            )
                          : const Icon(AppIcons.starProject),
                      label: Text(
                        vm.isRequestingDeviceCode
                            ? s.starGettingCode
                            : s.starGetCodeBtn,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ] else ...[
                    if (session != null && vm.hubSessionToken.isEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: cs.outlineVariant.withValues(alpha: 0.8),
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              s.starCodeHint,
                              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    height: 1.5,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            SelectableText(
                              session.userCode,
                              style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                                    color: cs.onSurface,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 3.5,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: session.userCode),
                                      );
                                      await openExternalUrl(
                                        session.verificationUri,
                                        allowedHosts: const {'github.com'},
                                      );
                                    },
                                    icon: const Icon(AppIcons.copy, size: 15),
                                    label: Text(
                                      s.starOpenAuthBtn,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      onPressed: () => openExternalUrl(
                        AppConfig.githubRepoUrl,
                        allowedHosts: const {'github.com'},
                      ),
                      icon: Icon(AppIcons.starProject, size: 16, color: starColor),
                      label: Text(s.starOpenRepoBtn),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: vm.isVerifyingStar
                          ? null
                          : () async {
                              final ok = await vm.verifyStarWithHub();
                              if (ok && ctx.mounted) {
                                Navigator.of(ctx).pop(true);
                              }
                            },
                      icon: vm.isVerifyingStar
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: cs.onPrimary,
                              ),
                            )
                          : const Icon(AppIcons.verified, size: 17),
                      label: Text(
                        vm.isVerifyingStar ? s.starVerifying : s.starVerifyNowBtn,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                  if (vm.starAuthMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      vm.starAuthMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.error, fontSize: 12.5),
                    ),
                  ],
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: TextButton.styleFrom(foregroundColor: cs.onSurfaceVariant),
                    child: Text(s.starLaterBtn),
                  ),
                ] else ...[
                  // ── 模式 B：未配置 Hub 域名时的本地软解锁体验 ──
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () async {
                      final opened = await vm.unlockByStar(openBrowser: true);
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop(true);
                      if (!opened) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.t(
                                '已复制 GitHub 仓库地址到剪贴板，欢迎前往点 Star！已为你解锁全部功能。',
                                'GitHub URL copied! All features unlocked.',
                              ),
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    icon: const Icon(AppIcons.starProject),
                    label: Text(s.starModalBtn),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () async {
                      await vm.unlockByStar(openBrowser: false);
                      if (ctx.mounted) Navigator.of(ctx).pop(true);
                    },
                    child: Text(s.starAlreadyBtn),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: TextButton.styleFrom(foregroundColor: cs.onSurfaceVariant),
                    child: Text(s.starLaterBtn),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PerkLine extends StatelessWidget {
  const _PerkLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(AppIcons.done, size: 16, color: cs.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}
