import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../icons/app_icons.dart';
import '../theme/mist_theme.dart';

/// 底部悬浮玻璃导航坞：白瓷胶囊 + 柔和投影 + BackdropFilter 真模糊，
/// 选中项是深色胶囊；图标用细线 DshIcons 字形。
/// 配合 Scaffold.extendBody 使用，滚动内容会从胶囊下方透出来被模糊。
class FloatingDock extends StatelessWidget {
  const FloatingDock({
    super.key,
    required this.currentIndex,
    required this.labels,
    required this.onSelected,
  });

  final int currentIndex;
  final (String, String, String) labels;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : cs.onSurface.withValues(alpha: 0.07);
    final items = [
      (AppIcons.cloud, AppIcons.cloud, labels.$1),
      (AppIcons.uploadToHost, AppIcons.uploadToHost, labels.$2),
      (AppIcons.share, AppIcons.share, labels.$3),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: floatingShadow(context),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: ShapeDecoration(
                      color: isDark
                          ? const Color(0xCC1D2026)
                          : const Color(0xD6FFFFFF),
                      shape: StadiumBorder(
                        side: BorderSide(color: hairline, width: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onSelected(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                height: 42,
                                decoration: ShapeDecoration(
                                  color: i == currentIndex
                                      ? cs.onSurface
                                      : Colors.transparent,
                                  shape: const StadiumBorder(),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      i == currentIndex
                                          ? items[i].$2
                                          : items[i].$1,
                                      size: 19,
                                      color: i == currentIndex
                                          ? cs.surface
                                          : cs.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      items[i].$3,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: i == currentIndex
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: i == currentIndex
                                            ? cs.surface
                                            : cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
