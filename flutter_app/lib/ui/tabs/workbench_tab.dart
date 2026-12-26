import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../icons/app_icons.dart';
import '../widgets/fade_slide_in.dart';

import '../sheets/manage_sheets.dart';
import '../sheets/star_unlock_dialog.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';

/// Tab 1「节点」：主力节点状态 + 优选节点管理（内置精选节点自动隐藏源 IP/域名）。
class WorkbenchTab extends StatelessWidget {
  const WorkbenchTab({super.key, required this.vm});
  final AppViewModel vm;

  void _showPreferHelpDialog(BuildContext context) {
    final s = vm.s;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
        constraints: const BoxConstraints(minWidth: 290, maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isDark
                          ? MistPalette.tileAmberBgDark
                          : MistPalette.tileAmberBgLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      AppIcons.question,
                      size: 18,
                      color: isDark
                          ? MistPalette.tileAmberFgDark
                          : MistPalette.tileAmberFgLight,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.preferHelpTitle,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                s.preferHelpBody,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(s.t('知道了', 'Got it')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    final s = vm.s;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.t('已复制：$label', 'Copied: $label')),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _refreshCloudRoutes(BuildContext context) async {
    final s = vm.s;
    if (!vm.starUnlocked) {
      final ok = await showStarUnlockDialog(
        context,
        vm: vm,
        featureName: s.curatedLocked,
      );
      if (!ok || !context.mounted) return;
      // 若刚刚通过云端真验证，verifyStarWithHub 已经自动写入最新云端节点，无需二次请求
      if (vm.cachedCloudNodes.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                s.t(
                  '已解锁并刷新 ${vm.cachedCloudNodes.length} 个云端优选节点！',
                  'Unlocked & loaded ${vm.cachedCloudNodes.length} live cloud routes!',
                ),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    }
    final (count, fromCloud, note) = await vm.refreshCloudRoutes();
    if (!context.mounted) return;
    final msg = note ??
        (count > 0
            ? (fromCloud
                ? s.t('已刷新 $count 个云端最新优选节点！', 'Refreshed $count live cloud routes!')
                : s.t('已恢复 $count 个缓存优选节点！', 'Restored $count cached routes!'))
            : s.t('当前优选节点已是最新。', 'Your edge routes are already up to date.'));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _runSpeedtest(BuildContext context) async {
    if (!vm.isDeployed) {
      vm.setTab(1);
      return;
    }
    await vm.runSpeedtest();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
    final warnColor = isDark ? MistPalette.warnDark : MistPalette.warnLight;
    final starColor = isDark ? MistPalette.starDark : MistPalette.starLight;
    final s = vm.s;

    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!vm.isDeployed)
          _EmptyNodeBanner(vm: vm, onGoDeploy: () => vm.setTab(1))
        else
          _ActiveNodeCard(
            vm: vm,
            okColor: okColor,
            onCopyUuid: () => _copy(context, vm.activeUuid ?? '', 'UUID'),
          ),
        const SizedBox(height: 16),

        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isDark
                          ? MistPalette.tileAmberBgDark
                          : MistPalette.tileAmberBgLight,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      AppIcons.workspace,
                      size: 17,
                      color: isDark
                          ? MistPalette.tileAmberFgDark
                          : MistPalette.tileAmberFgLight,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    s.preferNodes,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: s.preferHelpTip,
                    onPressed: () => _showPreferHelpDialog(context),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    icon: Icon(
                      AppIcons.question,
                      size: 16.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _SoftBadge(text: '${vm.preferEntries.length}', color: cs.secondary),
                  const Spacer(),
                  IconButton(
                    tooltip: s.addNodeTip,
                    onPressed: () => showAddPreferNodeDialog(context, vm: vm),
                    style: IconButton.styleFrom(
                      fixedSize: const Size(34, 34),
                      padding: EdgeInsets.zero,
                      backgroundColor:
                          isDark ? const Color(0xFF2C3037) : const Color(0xFFF3F4F6),
                      foregroundColor: cs.onSurface,
                      shape: const CircleBorder(),
                      side: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : cs.onSurface.withValues(alpha: 0.06),
                        width: 0.5,
                      ),
                    ),
                    icon: const Icon(AppIcons.add, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: _SoftActionChip(
                      icon: vm.isSyncingCloud
                          ? AppIcons.loading
                          : (vm.starUnlocked
                              ? AppIcons.refresh
                              : AppIcons.starProject),
                      iconBg: isDark
                          ? MistPalette.tileAmberBgDark
                          : MistPalette.tileAmberBgLight,
                      iconFg: starColor,
                      label: vm.isSyncingCloud
                          ? s.syncingCloud
                          : (vm.starUnlocked ? s.curatedUnlocked : s.curatedLocked),
                      loading: vm.isSyncingCloud,
                      onTap: vm.isSyncingCloud ? null : () => _refreshCloudRoutes(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SoftActionChip(
                      icon: vm.isSpeedTesting
                          ? AppIcons.loading
                          : AppIcons.inProgress,
                      iconBg: isDark
                          ? MistPalette.tilePurpleBgDark
                          : MistPalette.tilePurpleBgLight,
                      iconFg: isDark
                          ? MistPalette.tilePurpleFgDark
                          : MistPalette.tilePurpleFgLight,
                      label: vm.isSpeedTesting ? s.speedtesting : s.speedtest,
                      loading: vm.isSpeedTesting,
                      onTap: vm.isSpeedTesting ? null : () => _runSpeedtest(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (vm.isDeployed && vm.needsReExport) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: warnColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: warnColor.withValues(alpha: 0.28),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(AppIcons.share, size: 15, color: warnColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.reExportBanner,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: warnColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () => vm.setTab(2),
                        style: TextButton.styleFrom(
                          foregroundColor: warnColor,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          s.goReExport,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (vm.preferEntries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      s.emptyNodes,
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
                    ),
                  ),
                )
              else
                for (var i = 0; i < vm.preferEntries.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _NodeItemRow(
                    vm: vm,
                    index: i,
                    okColor: okColor,
                    warnColor: warnColor,
                  ),
                ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    AppIcons.refresh,
                    size: 13.5,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.refreshHint,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyNodeBanner extends StatelessWidget {
  const _EmptyNodeBanner({required this.vm, required this.onGoDeploy});
  final AppViewModel vm;
  final VoidCallback onGoDeploy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = vm.s;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MistBrandMark(size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.notDeployedTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.notDeployedSub,
                      style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onGoDeploy,
            icon: const Icon(AppIcons.uploadToHost, size: 17),
            label: Text(s.goDeployBtn),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
          ),
        ],
      ),
    );
  }
}

class _ActiveNodeCard extends StatelessWidget {
  const _ActiveNodeCard({
    required this.vm,
    required this.okColor,
    required this.onCopyUuid,
  });

  final AppViewModel vm;
  final Color okColor;
  final VoidCallback onCopyUuid;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;
    final health = vm.healthResult;
    final fastest = vm.fastestSpeed;

    final statusLabel = health == null
        ? s.unchecked
        : health.ok
            ? '200 OK'
            : s.abnormal;
    final statusColor = health == null
        ? cs.onSurface
        : health.ok
            ? okColor
            : cs.error;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark
                      ? MistPalette.tileGreenBgDark
                      : MistPalette.tileGreenBgLight,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  AppIcons.cloud,
                  size: 20,
                  color: isDark
                      ? MistPalette.tileGreenFgDark
                      : MistPalette.tileGreenFgLight,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vm.activeHost ?? '',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: onCopyUuid,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'UUID: ${vm.activeUuid}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(AppIcons.copy, size: 12.5, color: cs.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => vm.toggleActiveTls(!vm.activeUseTls),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                ),
                child: Text(
                  vm.activeUseTls ? '443 TLS' : '80 HTTP',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _MetricCell(
                  value: fastest != null ? '${fastest.latencyMs} ms' : '--',
                  label: s.fastestLatency,
                  valueColor: fastest != null ? okColor : null,
                ),
              ),
              Expanded(
                child: _MetricCell(
                  value: statusLabel,
                  label: s.workerStatus,
                  valueColor: statusColor,
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: vm.isCheckingHealth ? null : vm.checkHealth,
                icon: vm.isCheckingHealth
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(AppIcons.verified, size: 16),
                label: Text(vm.isCheckingHealth ? s.checking : s.check200),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  minimumSize: Size.zero,
                  backgroundColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF2C3037)
                          : const Color(0xFFF3F4F6),
                  foregroundColor: cs.onSurface,
                ),
              ),
            ],
          ),

          if (health != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: (health.ok ? okColor : cs.error).withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                health.diagnosis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: health.ok ? okColor : cs.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.value, required this.label, this.valueColor});
  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: valueColor ?? cs.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _SoftActionChip extends StatelessWidget {
  const _SoftActionChip({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.label,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF2A2E35) : const Color(0xFFF3F4F6);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE7E8EA);

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: loading
                    ? Padding(
                        padding: const EdgeInsets.all(6),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: iconFg,
                        ),
                      )
                    : Icon(icon, size: 16, color: iconFg),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NodeItemRow extends StatelessWidget {
  const _NodeItemRow({
    required this.vm,
    required this.index,
    required this.okColor,
    required this.warnColor,
  });

  final AppViewModel vm;
  final int index;
  final Color okColor;
  final Color warnColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;
    final entry = vm.preferEntries[index];
    final key = '${entry.address}:${entry.port}';
    final speed = vm.speedMap[key];
    final isFastest = vm.fastestNodeKey == key;

    final dotColor = speed == null
        ? cs.outline
        : speed.ok
            ? okColor
            : cs.error;

    // 内置/云端精选节点优雅显示协议线路或参考延迟，不暴露源地址；用户自建节点正常展示完整地址
    final displayTitle = (s.isEn && entry.remarkEn != null && entry.remarkEn!.isNotEmpty)
        ? entry.remarkEn!
        : s.displayRemark(entry.remark);
    final subtitleText = entry.isBuiltIn
        ? s.builtInSubtitle(
            useTls: vm.activeUseTls,
            cloudRttMs: entry.cloudRttMs,
            cloudRegion: entry.cloudRegion,
          )
        : (speed != null && speed.ip.isNotEmpty
            ? '${entry.address}:${entry.port} · ${speed.ip}'
            : '${entry.address}:${entry.port}');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF23262C) : const Color(0xFFF4F4F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFastest
              ? okColor.withValues(alpha: 0.5)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFECEDF0)),
          width: isFastest ? 1.0 : 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      displayTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    if (isFastest) _SoftBadge(text: s.fastestBadge, color: okColor),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleText,
                  style: TextStyle(
                    fontFamily: entry.isBuiltIn ? null : 'monospace',
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (speed != null) ...[
            const SizedBox(width: 8),
            _SoftBadge(
              text: speed.ok
                  ? '${speed.latencyMs} ms'
                  : s.displaySpeedDetail(speed.detail),
              color: !speed.ok
                  ? cs.error
                  : (speed.latencyMs ?? 999) <= 450
                      ? okColor
                      : warnColor,
            ),
          ],
          IconButton(
            tooltip: s.remove,
            icon: Icon(AppIcons.close, size: 17, color: cs.onSurfaceVariant),
            visualDensity: VisualDensity.compact,
            onPressed: () => vm.removePreferNode(index),
          ),
        ],
      ),
    );
  }
}

class _SoftBadge extends StatelessWidget {
  const _SoftBadge({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}
