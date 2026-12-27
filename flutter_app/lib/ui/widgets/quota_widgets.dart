import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../icons/app_icons.dart';
import '../theme/mist_theme.dart';

/// 紧凑数字格式化（如 1250 -> 1.3k，98400 -> 98.4k）。
String formatCompactCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 10000) return '${(n / 1000).toStringAsFixed(1)}k';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(2)}k';
  return '$n';
}

/// 额度状态色：绿（<60%）→ 琥珀（60%~85%）→ 红（>=85%）。
Color quotaStatusColor(
  BuildContext context, {
  required double usedRatio,
  required bool available,
}) {
  final cs = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  if (!available) return cs.onSurfaceVariant.withValues(alpha: 0.45);
  if (usedRatio >= 0.85) return cs.error;
  if (usedRatio >= 0.60) {
    return isDark ? MistPalette.warnDark : MistPalette.warnLight;
  }
  return isDark ? MistPalette.okDark : MistPalette.okLight;
}

/// 精致极简的圆形额度进度环（纯 Flutter CustomPainter 手绘，类似 AI Agent 额度环）。
/// 环弧代表「剩余额度」比例：满绿饱满、消耗后按比例缩短并自动变色。
class QuotaRingGauge extends StatelessWidget {
  const QuotaRingGauge({
    super.key,
    required this.remainingRatio,
    required this.color,
    this.size = 46,
    this.strokeWidth = 4.2,
    this.loading = false,
    this.available = true,
    this.centerText,
  });

  final double remainingRatio;
  final Color color;
  final double size;
  final double strokeWidth;
  final bool loading;
  final bool available;
  final String? centerText;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : cs.onSurface.withValues(alpha: 0.08);
    final displayText = centerText ??
        (available ? '${(remainingRatio * 100).round()}%' : '--');

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (loading)
            SizedBox(
              width: size - 4,
              height: size - 4,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: cs.primary.withValues(alpha: 0.65),
              ),
            )
          else
            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: available ? remainingRatio.clamp(0.0, 1.0) : 0.0,
              ),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  progress: value,
                  color: color,
                  trackColor: trackColor,
                  strokeWidth: strokeWidth,
                ),
              ),
            ),
          Text(
            loading ? '...' : displayText,
            style: TextStyle(
              fontSize: size <= 42 ? 10 : 11,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
              color: available ? cs.onSurface : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.005) return;

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweep = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

/// 近 24 小时请求分布极简圆角细柱图（纯 CustomPainter，零第三方依赖）。
class MiniSparkBars extends StatelessWidget {
  const MiniSparkBars({
    super.key,
    required this.values,
    required this.color,
    this.height = 68,
  });

  final List<int> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emptyColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : cs.onSurface.withValues(alpha: 0.07);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparkBarsPainter(
          values: values.isEmpty ? List<int>.filled(24, 0) : values,
          color: color,
          emptyColor: emptyColor,
        ),
      ),
    );
  }
}

class _SparkBarsPainter extends CustomPainter {
  _SparkBarsPainter({
    required this.values,
    required this.color,
    required this.emptyColor,
  });

  final List<int> values;
  final Color color;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count == 0) return;
    final maxVal = values.fold<int>(0, math.max);
    final gap = 3.5;
    final barW = math.max(2.0, (size.width - gap * (count - 1)) / count);

    for (var i = 0; i < count; i++) {
      final v = values[i];
      final x = i * (barW + gap);
      final ratio = maxVal > 0 ? (v / maxVal) : 0.0;
      final h = v > 0
          ? math.max(5.0, ratio * (size.height - 4))
          : 3.0;
      final isPeak = maxVal > 0 && v == maxVal;
      final paint = Paint()
        ..color = v == 0
            ? emptyColor
            : (isPeak ? color : color.withValues(alpha: 0.48 + 0.36 * ratio))
        ..style = PaintingStyle.fill;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, barW, h),
        const Radius.circular(3),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkBarsPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// 当旧 Token 缺少 `Account Analytics: Read` 权限时的 10 秒补权提示弹窗。
Future<void> showAnalyticsPermissionGuideDialog(
  BuildContext context, {
  required S s,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        constraints: const BoxConstraints(minWidth: 290, maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(AppIcons.chart, color: cs.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.t('开启每日额度与节点统计', 'Enable Quota & Analytics'),
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.t(
                  '当前 API Token 缺少只读分析权限（不影响正常部署和使用节点）。如需查看每日 10 万免费额度圆环与各节点流量面板，只需 10 秒补一条只读权限：\n\n'
                  '1. 打开 Cloudflare 控制台 → API 凭据 → API 令牌，编辑你当前的令牌（或新建一个）；\n'
                  '2. 在「账户权限」里点击添加，选择「账户分析（Account Analytics）」→「读取（Read）」并保存；\n'
                  '3. 若是新建的令牌，点工作台右上角「+ 添加账号」粘贴即可自动更新覆盖。',
                  'Your current API Token does not include read-only analytics permission (deployments still work normally). To enable daily 100k quota rings and worker traffic stats:\n\n'
                  '1. Open Cloudflare Dashboard → API Credentials → API Tokens and edit your token (or create a new one);\n'
                  '2. Add Account permission: "Account Analytics" → "Read" and save;\n'
                  '3. If you created a new token, tap "+ Add Account" to update it automatically.',
                ),
                style: TextStyle(
                  fontSize: 13,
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
      );
    },
  );
}

/// 单个 MistPort Worker 详细数据玻璃底部面板（今日请求、成功率、错误数、CPU 耗时、近 24 小时柱状图）。
Future<void> showWorkerMetricsSheet(
  BuildContext context, {
  required CfWorkerItem item,
  required String displayHost,
  required bool displayUseTls,
  required bool isActive,
  required AccountQuotaSnapshot? quota,
  required S s,
  required VoidCallback onUse,
  required VoidCallback onEdit,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
      final warnColor = isDark ? MistPalette.warnDark : MistPalette.warnLight;
      final metrics = quota?.byScript[item.scriptName];
      final hasMetrics = quota != null && quota.ok;
      final reqs = metrics?.requests ?? 0;
      final errs = metrics?.errors ?? 0;
      final subreqs = metrics?.subrequests ?? 0;
      final successPct = metrics != null && metrics.requests > 0
          ? '${(metrics.successRate * 100).toStringAsFixed(1)}%'
          : '--';
      final cpuStr = metrics != null && metrics.cpuP50Us > 0
          ? '${metrics.cpuP50Ms.toStringAsFixed(2)} ms'
          : '--';
      final hourly = metrics?.hourlyCounts ?? List<int>.filled(24, 0);
      final peak = hourly.fold<int>(0, math.max);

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
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDark
                          ? MistPalette.tileGreenBgDark
                          : MistPalette.tileGreenBgLight,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      AppIcons.chart,
                      size: 19,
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
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.scriptName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            if (isActive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: okColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  s.workerInUse,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: okColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$displayHost · ${displayUseTls ? '443 TLS' : '80 HTTP'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (quota != null && quota.permissionMissing)
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(AppIcons.tip, size: 17, color: warnColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.t(
                                '当前 Token 未开启「账户分析:读取」权限',
                                'Token missing "Account Analytics: Read"',
                              ),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.t(
                          '在 Cloudflare 令牌里补充只读权限「账户分析 → 读取」后，这里即可展示该节点的今日请求数、成功率、CPU 耗时与 24 小时波动趋势。',
                          'Add read-only "Account Analytics: Read" to your Cloudflare token to view daily requests, success rate, CPU time, and 24h trends here.',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                // 4 格核心数据
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: s.t('今日请求', 'Today Reqs'),
                        value: hasMetrics ? formatCompactCount(reqs) : '--',
                        accent: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: s.t('成功率', 'Success'),
                        value: hasMetrics ? successPct : '--',
                        accent: okColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: s.t('错误 / 子请求', 'Err / Subreq'),
                        value: hasMetrics
                            ? '$errs / ${formatCompactCount(subreqs)}'
                            : '--',
                        accent: errs > 0 ? cs.error : cs.onSurface,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: s.t('CPU 中位耗时', 'CPU P50'),
                        value: hasMetrics ? cpuStr : '--',
                        accent: cs.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 近 24 小时迷你柱状图
                GlassCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            s.t('近 24 小时请求分布', 'Last 24h Requests'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            peak > 0
                                ? s.t('峰值 ${formatCompactCount(peak)}/时', 'Peak ${formatCompactCount(peak)}/h')
                                : s.t('暂无流量', 'No traffic'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      MiniSparkBars(
                        values: hourly,
                        color: okColor,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.t('24 小时前', '24h ago'),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                            ),
                          ),
                          Text(
                            s.t('12 小时前', '12h ago'),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                            ),
                          ),
                          Text(
                            s.t('现在', 'Now'),
                            style: TextStyle(
                              fontSize: 10.5,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onEdit();
                      },
                      icon: const Icon(AppIcons.edit, size: 16),
                      label: Text(s.t('修改配置', 'Edit')),
                    ),
                  ),
                  if (!isActive) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onUse();
                        },
                        icon: const Icon(AppIcons.done, size: 16),
                        label: Text(s.t('设为当前使用', 'Use Node')),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF23262C) : const Color(0xFFF6F7F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : const Color(0xFFECEDF0),
          width: 0.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFamily: 'monospace',
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
