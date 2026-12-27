import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../../data/release_checker.dart';
import '../../data/url_opener.dart';
import '../icons/app_icons.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';

/// 右上角「公告、版本检查与联系反馈」磨砂玻璃底部弹层。
Future<void> showNoticeSheet(BuildContext context, {required AppViewModel vm}) async {
  vm.markNoticeRead();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _NoticeSheetBody(vm: vm),
  );
}

class _NoticeSheetBody extends StatefulWidget {
  const _NoticeSheetBody({required this.vm});
  final AppViewModel vm;

  @override
  State<_NoticeSheetBody> createState() => _NoticeSheetBodyState();
}

class _NoticeSheetBodyState extends State<_NoticeSheetBody> {
  bool _checking = false;
  bool _checked = false;
  AppReleaseInfo? _latest;

  @override
  void initState() {
    super.initState();
    unawaited(_checkUpdate());
    unawaited(widget.vm.refreshRemoteNotice());
  }

  Future<void> _checkUpdate() async {
    if (_checking) return;
    setState(() => _checking = true);
    final info = await fetchLatestRelease();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _checked = true;
      _latest = info;
    });
  }

  Future<void> _openLink(
    String url,
    String label, {
    Set<String>? allowedHosts = const {'github.com'},
  }) async {
    final opened = await openExternalUrl(url, allowedHosts: allowedHosts);
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.vm.s.t('已复制 $label 地址：$url', 'Copied $label URL: $url')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) => _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final vm = widget.vm;
    final s = vm.s;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final starColor = isDark ? MistPalette.starDark : MistPalette.starLight;
    final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
    final hasNewer = _latest != null &&
        compareAppVersions(_latest!.version, AppConfig.appVersion) > 0;
    final remote = vm.remoteNotice;
    final noticeTitle = remote != null
        ? (s.isEn ? remote.titleEn : remote.title)
        : s.noticeTitle;
    final noticeItems = remote != null && remote.items.isNotEmpty
        ? (s.isEn ? remote.itemsEn : remote.items)
        : s.noticeItems;
    final noticeDate =
        remote != null && remote.date.isNotEmpty ? remote.date : AppConfig.defaultNoticeDate;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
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
                          noticeTitle,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          s.t(
                            '当前版本 v${AppConfig.appVersion} · 公告 $noticeDate',
                            'v${AppConfig.appVersion} · Notice $noticeDate',
                          ),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _checking ? null : _checkUpdate,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: _checking
                        ? SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: cs.primary,
                            ),
                          )
                        : const Icon(AppIcons.checkUpdate, size: 15),
                    label: Text(
                      _checking ? s.checkingUpdate : s.checkUpdateBtn,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 版本检查结果卡片
              if (_checked) ...[
                GlassCard(
                  padding: const EdgeInsets.all(15),
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_latest == null) ...[
                        Row(
                          children: [
                            Icon(AppIcons.offline, size: 16, color: cs.onSurfaceVariant),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.t(
                                  '暂时无法连接 GitHub 检查更新，可开启代理后重试或直接前往 Releases 查看。',
                                  'Unable to reach GitHub right now. Retry with proxy enabled or open Releases directly.',
                                ),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _openLink(AppConfig.githubReleasesUrl, 'Releases'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(38),
                          ),
                          icon: const Icon(AppIcons.openExternal, size: 15),
                          label: Text(s.openReleasesBtn),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Icon(
                              hasNewer ? AppIcons.checkUpdate : AppIcons.verified,
                              size: 18,
                              color: hasNewer ? cs.primary : okColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                hasNewer
                                    ? s.t(
                                        '发现新版本 ${_latest!.tagName}（当前 v${AppConfig.appVersion}）',
                                        'Update available: ${_latest!.tagName} (current v${AppConfig.appVersion})',
                                      )
                                    : s.t(
                                        '已是最新版本（${_latest!.tagName}）',
                                        'You are up to date (${_latest!.tagName})',
                                      ),
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: hasNewer ? cs.primary : okColor,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        if (_latest!.notes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxHeight: 160),
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: SingleChildScrollView(
                              child: Text(
                                _latest!.notes,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (hasNewer) ...[
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: () => _openLink(
                              _latest!.htmlUrl,
                              'Release',
                              allowedHosts: const {'github.com'},
                            ),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(40),
                            ),
                            icon: const Icon(AppIcons.download, size: 16),
                            label: Text(s.downloadUpdateBtn),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 公告要点列表
              GlassCard(
                padding: const EdgeInsets.all(16),
                radius: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < noticeItems.length; i++) ...[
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
                              noticeItems[i],
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
                s.feedbackHeader,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: () => _openLink(AppConfig.githubRepoUrl, 'README'),
                icon: const Icon(AppIcons.skill, size: 17),
                label: Text(s.readReadme),
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openLink(AppConfig.githubIssuesUrl, 'GitHub Issues'),
                      icon: const Icon(AppIcons.bug, size: 18),
                      label: Text(s.openIssues),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _openLink(AppConfig.githubRepoUrl, 'GitHub'),
                      icon: Icon(AppIcons.starProject, size: 18, color: starColor),
                      label: Text(s.giveStar),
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
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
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
      ),
    );
  }
}
