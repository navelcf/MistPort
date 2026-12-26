import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/app_icons.dart';

import '../../config.dart';
import '../../data/url_opener.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';

/// 右上角「公告与联系反馈」磨砂玻璃底部弹层。
Future<void> showNoticeSheet(BuildContext context, {required AppViewModel vm}) async {
  vm.markNoticeRead();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final starColor = isDark ? MistPalette.starDark : MistPalette.starLight;

      Future<void> openLink(String url, String label) async {
        final opened = await openExternalUrl(url);
        if (!ctx.mounted) return;
        if (!opened) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text('已复制 $label 地址：$url'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(AppIcons.announcement, color: cs.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vm.s.noticeTitle,
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          vm.s.t(
                            '版本 v${AppConfig.appVersion} · 更新于 ${AppConfig.defaultNoticeDate}',
                            'Version v${AppConfig.appVersion} · Updated ${AppConfig.defaultNoticeDate}',
                          ),
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 公告要点列表
              GlassCard(
                padding: const EdgeInsets.all(16),
                radius: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < vm.s.noticeItems.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: cs.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              vm.s.noticeItems[i],
                              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                    height: 1.5,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Text(
                vm.s.feedbackHeader,
                style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => openLink(AppConfig.githubIssuesUrl, 'GitHub Issues'),
                      icon: const Icon(AppIcons.bug, size: 18),
                      label: Text(vm.s.openIssues),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => openLink(AppConfig.githubRepoUrl, 'GitHub'),
                      icon: Icon(AppIcons.starProject, size: 18, color: starColor),
                      label: Text(vm.s.giveStar),
                    ),
                  ),
                ],
              ),

              if (AppConfig.contactEmail.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: AppConfig.contactEmail),
                    );
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text('已复制联系邮箱：${AppConfig.contactEmail}'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(AppIcons.mail, size: 18),
                  label: const Text('联系邮箱：${AppConfig.contactEmail}'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
