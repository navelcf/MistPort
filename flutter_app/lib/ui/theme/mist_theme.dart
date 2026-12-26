import 'package:material_ui/material_ui.dart';

/// ─────────────────────────────────────────────────────────────
/// MistPort 设计规范（改任何页面前先看这里）
///
/// 参考 dsh-go 的「安静卡片」体系：
/// 1. 背景：纯色平涂；卡片不是白底描边，而是比底色深一点的灰
///    （onSurface 4.5% 填充 + 6% 发丝线 0.5px），不投影
/// 2. 颜色：一屏只有一个强调色（默认石墨近黑）；彩色只出现在 34px 的
///    淡底图标徽章（同色 14%）和状态语义里
/// 3. 圆角阶梯：6（角标）/ 10（图标块、小件）/ 14（输入框、按钮）/
///    20（卡片）/ 28（弹层）/ 胶囊（chip、选择器、导航）
/// 4. 字号：12 / 13 / 14 / 15 / 17 / 26
/// 5. 间距：全部是 4 的倍数（4 / 8 / 12 / 16 / 20 / 24）
/// 6. 投影只给「浮在页面上的 chrome」：顶部圆钮、底部导航坞
/// ─────────────────────────────────────────────────────────────

/// 主题预设：一套主题只提供「一个强调色」。
/// 背景一律使用 [MistColors] 里冻结的纯色，不再为每套主题各配背景和光晕，
/// 这样切主题时整页只有按钮、选中态、图标换色，其余保持干净统一。
@immutable
class MistPreset {
  const MistPreset({
    required this.id,
    required this.zhName,
    required this.enName,
    required this.primaryLight,
    required this.primaryDark,
    required this.onPrimaryLight,
    required this.onPrimaryDark,
    required this.softLight,
    required this.softDark,
  });

  final String id;
  final String zhName;
  final String enName;
  final Color primaryLight;
  final Color primaryDark;
  final Color onPrimaryLight;
  final Color onPrimaryDark;
  final Color softLight;
  final Color softDark;

  String label(bool isEn) => isEn ? enName : zhName;

  /// 1. 石墨 Graphite（默认）：中性近黑，最耐看
  static const graphite = MistPreset(
    id: 'graphite',
    zhName: '石墨',
    enName: 'Graphite',
    primaryLight: Color(0xFF1F2126),
    primaryDark: Color(0xFFE3E5EA),
    onPrimaryLight: Colors.white,
    onPrimaryDark: Color(0xFF16181C),
    softLight: Color(0xFFE8EAEE),
    softDark: Color(0xFF2A2D33),
  );

  /// 2. 雾蓝 Mist
  static const mist = MistPreset(
    id: 'mist',
    zhName: '雾蓝',
    enName: 'Mist',
    primaryLight: Color(0xFF3F5FAE),
    primaryDark: Color(0xFF97B1F0),
    onPrimaryLight: Colors.white,
    onPrimaryDark: Color(0xFF101B33),
    softLight: Color(0xFFE8EFFD),
    softDark: Color(0xFF25304A),
  );

  /// 3. 黛青 Teal Ink
  static const daiqing = MistPreset(
    id: 'daiqing',
    zhName: '黛青',
    enName: 'Teal Ink',
    primaryLight: Color(0xFF236185),
    primaryDark: Color(0xFF8CB9D7),
    onPrimaryLight: Colors.white,
    onPrimaryDark: Color(0xFF0D1F2B),
    softLight: Color(0xFFE4EEF5),
    softDark: Color(0xFF22343F),
  );

  /// 4. 暮紫 Dusk
  static const dusk = MistPreset(
    id: 'dusk',
    zhName: '暮紫',
    enName: 'Dusk',
    primaryLight: Color(0xFF6A5A8C),
    primaryDark: Color(0xFFB8ABD2),
    onPrimaryLight: Colors.white,
    onPrimaryDark: Color(0xFF1F1A29),
    softLight: Color(0xFFEDE9F6),
    softDark: Color(0xFF2F2A3B),
  );

  /// 5. 松石 Jade
  static const turquoise = MistPreset(
    id: 'turquoise',
    zhName: '松石',
    enName: 'Jade',
    primaryLight: Color(0xFF2E6E68),
    primaryDark: Color(0xFF8DBEB7),
    onPrimaryLight: Colors.white,
    onPrimaryDark: Color(0xFF0D211F),
    softLight: Color(0xFFE2F0EE),
    softDark: Color(0xFF213633),
  );

  /// 6. 琥珀 Amber
  static const amber = MistPreset(
    id: 'amber',
    zhName: '琥珀',
    enName: 'Amber',
    primaryLight: Color(0xFF8A6234),
    primaryDark: Color(0xFFCCAC87),
    onPrimaryLight: Colors.white,
    onPrimaryDark: Color(0xFF271A0C),
    softLight: Color(0xFFF3EBE0),
    softDark: Color(0xFF383021),
  );

  static const all = [graphite, mist, daiqing, dusk, turquoise, amber];
}

/// 中性色（浅色 / 深色各一套，所有页面共用，不再各自写死颜色）。
abstract final class MistColors {
  static const bgLight = Color(0xFFF4F4F6);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceAltLight = Color(0xFFE9EAEC);
  static const lineLight = Color(0xFFE3E4E8);
  static const textLight = Color(0xFF16181D);
  static const mutedLight = Color(0xFF747983);

  static const bgDark = Color(0xFF0E1013);
  static const surfaceDark = Color(0xFF181A1E);
  static const surfaceAltDark = Color(0xFF202329);
  static const lineDark = Color(0xFF2A2D33);
  static const textDark = Color(0xFFECEEF2);
  static const mutedDark = Color(0xFF979CA5);
}

/// 悬浮 chrome（顶栏圆钮、底部导航坞、主按钮）专用柔和投影：只给浮起来的东西。
List<BoxShadow> floatingShadow(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.05),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.03),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];
}

/// 语义色（只用于状态，不做装饰）。
abstract final class MistPalette {
  static const okLight = Color(0xFF1F7A52);
  static const okDark = Color(0xFF6DD3A4);
  static const warnLight = Color(0xFFA8631F);
  static const warnDark = Color(0xFFE8B06B);
  static const dangerLight = Color(0xFFB0443F);
  static const dangerDark = Color(0xFFE69089);
  static const starLight = Color(0xFFC2822A);
  static const starDark = Color(0xFFEBC06D);

  // —— 兼容原 Gemini 页面引用的旧字段名（视觉值已对齐 v3 低饱和色板）——
  static const ink = Color(0xFF16181D);
  static const inkMuted = Color(0xFF747983);
  static const paper = Color(0xFFECEEF2);
  static const paperMuted = Color(0xFF979CA5);
  static const shadowInk = Color(0xFF0B0D10);
  static const ruleLight = Color(0xFFE4E5E9);
  static const ruleDark = Color(0xFF2A2D33);

  static const tileGreenBgLight = Color(0xFFDFEEE5);
  static const tileGreenFgLight = Color(0xFF1F7A52);
  static const tileGreenBgDark = Color(0xFF1E3328);
  static const tileGreenFgDark = Color(0xFF6DD3A4);

  static const tileAmberBgLight = Color(0xFFF3E8D8);
  static const tileAmberFgLight = Color(0xFFA8631F);
  static const tileAmberBgDark = Color(0xFF33271A);
  static const tileAmberFgDark = Color(0xFFE8B06B);

  static const tilePurpleBgLight = Color(0xFFECE6F3);
  static const tilePurpleFgLight = Color(0xFF6A5A8C);
  static const tilePurpleBgDark = Color(0xFF2E2838);
  static const tilePurpleFgDark = Color(0xFFB8ABD2);

  static const tileBlueBgLight = Color(0xFFE0ECF2);
  static const tileBlueFgLight = Color(0xFF236185);
  static const tileBlueBgDark = Color(0xFF20303B);
  static const tileBlueFgDark = Color(0xFF8CB9D7);
}

class MistThemeExt extends ThemeExtension<MistThemeExt> {
  const MistThemeExt({required this.preset});
  final MistPreset preset;

  static MistPreset presetOf(BuildContext context) =>
      Theme.of(context).extension<MistThemeExt>()?.preset ?? MistPreset.graphite;

  @override
  MistThemeExt copyWith({MistPreset? preset}) =>
      MistThemeExt(preset: preset ?? this.preset);

  @override
  MistThemeExt lerp(MistThemeExt? other, double t) =>
      other == null ? this : (t < 0.5 ? this : other);
}

class MistTheme {
  static ThemeData light(MistPreset preset) {
    final cs = ColorScheme(
      brightness: Brightness.light,
      primary: preset.primaryLight,
      onPrimary: preset.onPrimaryLight,
      primaryContainer: preset.softLight,
      onPrimaryContainer: MistColors.textLight,
      secondary: const Color(0xFF4A4F58),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE9EBEF),
      onSecondaryContainer: MistColors.textLight,
      tertiary: const Color(0xFF4A4F58),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFE9EBEF),
      onTertiaryContainer: MistColors.textLight,
      error: MistPalette.dangerLight,
      onError: Colors.white,
      errorContainer: const Color(0xFFFBE9E7),
      onErrorContainer: const Color(0xFF6B2320),
      surface: MistColors.surfaceLight,
      onSurface: MistColors.textLight,
      onSurfaceVariant: MistColors.mutedLight,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF7F8FA),
      surfaceContainer: MistColors.surfaceAltLight,
      surfaceContainerHigh: const Color(0xFFEAECEF),
      surfaceContainerHighest: const Color(0xFFE4E6EB),
      surfaceTint: Colors.transparent,
      outline: const Color(0xFFC3C7CF),
      outlineVariant: MistColors.lineLight,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _build(cs, preset: preset);
  }

  static ThemeData dark(MistPreset preset) {
    final cs = ColorScheme(
      brightness: Brightness.dark,
      primary: preset.primaryDark,
      onPrimary: preset.onPrimaryDark,
      primaryContainer: preset.softDark,
      onPrimaryContainer: MistColors.textDark,
      secondary: const Color(0xFFB3B8C2),
      onSecondary: const Color(0xFF1A1C21),
      secondaryContainer: const Color(0xFF2A2E35),
      onSecondaryContainer: MistColors.textDark,
      tertiary: const Color(0xFFB3B8C2),
      onTertiary: const Color(0xFF1A1C21),
      tertiaryContainer: const Color(0xFF2A2E35),
      onTertiaryContainer: MistColors.textDark,
      error: MistPalette.dangerDark,
      onError: const Color(0xFF331513),
      errorContainer: const Color(0xFF47211F),
      onErrorContainer: const Color(0xFFF8D9D7),
      surface: MistColors.surfaceDark,
      onSurface: MistColors.textDark,
      onSurfaceVariant: MistColors.mutedDark,
      surfaceContainerLowest: const Color(0xFF121418),
      surfaceContainerLow: const Color(0xFF1C1F24),
      surfaceContainer: MistColors.surfaceAltDark,
      surfaceContainerHigh: const Color(0xFF252830),
      surfaceContainerHighest: const Color(0xFF2B2F37),
      surfaceTint: Colors.transparent,
      outline: const Color(0xFF5C626B),
      outlineVariant: MistColors.lineDark,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _build(cs, preset: preset);
  }

  static ThemeData _build(ColorScheme cs, {required MistPreset preset}) {
    final isDark = cs.brightness == Brightness.dark;
    final line = cs.outlineVariant;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: isDark ? MistColors.bgDark : MistColors.bgLight,
    );

    RoundedSuperellipseBorder radius(double r, {BorderSide? side}) =>
        RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(r),
          side: side ?? BorderSide.none,
        );

    return base.copyWith(
      extensions: [MistThemeExt(preset: preset)],
      textTheme: _textTheme(cs.onSurface),
      dividerTheme: DividerThemeData(thickness: 1, color: line, space: 1),
      iconTheme: IconThemeData(color: cs.onSurfaceVariant, size: 22),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          backgroundColor: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : cs.onSurface.withValues(alpha: 0.05),
          foregroundColor: cs.onSurface,
          side: BorderSide.none,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF25282E) : const Color(0xFFF3F4F6),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
        hintStyle: TextStyle(
          color: cs.onSurfaceVariant.withValues(alpha: 0.7),
          fontSize: 13,
        ),
        helperStyle: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
        errorStyle: TextStyle(color: cs.error, fontSize: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.error, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        shape: radius(28),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: cs.outline,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        indicatorColor: cs.onSurface.withValues(alpha: isDark ? 0.14 : 0.08),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? cs.onSurface : cs.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? cs.onSurface : cs.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const StadiumBorder(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return cs.onPrimary;
          return isDark ? const Color(0xFF8A9099) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return cs.primary;
          return isDark ? const Color(0xFF3A3F47) : const Color(0xFFDADDE3);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }

  /// 全站字号阶梯：12 / 13 / 14 / 15 / 17 / 26，不再出现 11.5、12.5、13.5 这种半档。
  static TextTheme _textTheme(Color text) {
    return TextTheme(
      titleLarge: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.25,
        color: text,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.35,
        color: text,
      ),
      titleSmall: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: text,
      ),
      bodyLarge: TextStyle(fontSize: 15, height: 1.55, color: text),
      bodyMedium: TextStyle(fontSize: 14, height: 1.55, color: text),
      bodySmall: TextStyle(fontSize: 12, height: 1.45, color: text),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: text,
      ),
      labelMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: text,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: text,
      ),
    );
  }
}
/// 极简几何端口徽标（随当前主题主色自然呼应）。
class MistBrandMark extends StatelessWidget {
  const MistBrandMark({super.key, this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = size * 0.30;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: CustomPaint(
        painter: _MistGlyphPainter(color: cs.onPrimary),
      ),
    );
  }
}

class _MistGlyphPainter extends CustomPainter {
  const _MistGlyphPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.24, h * 0.64)
      ..lineTo(w * 0.36, h * 0.34)
      ..lineTo(w * 0.50, h * 0.54)
      ..lineTo(w * 0.64, h * 0.34)
      ..lineTo(w * 0.76, h * 0.64);
    canvas.drawPath(path, stroke);

    canvas.drawLine(
      Offset(w * 0.30, h * 0.74),
      Offset(w * 0.70, h * 0.74),
      stroke..strokeWidth = size.width * 0.065,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.25), w * 0.055, fill);
  }

  @override
  bool shouldRepaint(covariant _MistGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 圆角默认 20，不投影、不玻璃、不嵌套 —— 躺着的卡片保持安静。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.radius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFEDEEF1),
        width: 0.5,
      ),
    );
    final card = Material(
      color: isDark ? Colors.white.withValues(alpha: 0.055) : Colors.white,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
    if (isDark) return card;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: card,
    );
  }
}

/// 淡底图标徽章：34×34、圆角 10、同色 14% 底，一卡一色只作类目锚点，不抢文字。
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 34,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}

/// 分组小标题（在卡片外面，13px 次要色），右侧可挂计数或操作按钮。
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// 小胶囊标签：淡色底 + 同色文字，用于延迟、数量、最快推荐等短信息。
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// 二选一 / 三选一的段控（替代原来的一排大胶囊）。
class SegmentedSelector extends StatelessWidget {
  const SegmentedSelector({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quiet = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : cs.onSurface.withValues(alpha: 0.05);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(color: quiet, shape: const StadiumBorder()),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: i == index ? cs.onSurface : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          i == index ? FontWeight.w600 : FontWeight.w500,
                      color: i == index ? cs.surface : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}



// ─────────────────────────────────────────────────────────────
// 兼容层：原 Gemini 页面引用的旧组件名，实现换成 v3 的视觉
// （安静灰卡 / 白瓷胶囊 / 纯色背景），调用处不用改。
// ─────────────────────────────────────────────────────────────

/// 兼容旧名 `GlassCard`：现在就是安静灰卡（比底色深一点的灰 + 0.5px 发丝线）。
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.onTap,
    this.highlightBorderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? highlightBorderColor;

  @override
  Widget build(BuildContext context) {
    if (highlightBorderColor == null) {
      return AppCard(
        padding: padding,
        onTap: onTap,
        radius: radius,
        child: child,
      );
    }
    final cs = Theme.of(context).colorScheme;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: highlightBorderColor!, width: 1),
    );
    return Material(
      color: cs.brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.055)
          : Colors.white,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// 兼容旧名 `FloatingChromePill`：白瓷胶囊（带柔和投影），circle = true 时是圆钮。
class FloatingChromePill extends StatelessWidget {
  const FloatingChromePill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.onTap,
    this.circle = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : cs.onSurface.withValues(alpha: 0.06);
    final shape = circle ? const CircleBorder() : const StadiumBorder();

    final material = Material(
      type: MaterialType.transparency,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              customBorder: shape,
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );

    if (circle) {
      return Container(
        decoration: BoxDecoration(
          color: cs.surface,
          shape: BoxShape.circle,
          border: Border.all(color: hairline, width: 0.5),
          boxShadow: floatingShadow(context),
        ),
        child: material,
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: cs.surface,
        shape: StadiumBorder(side: BorderSide(color: hairline, width: 0.5)),
        shadows: floatingShadow(context),
      ),
      child: material,
    );
  }
}

/// 兼容旧名 `GlassIconButton`：40px 白色圆钮 + 柔和投影 + 可选未读小点。
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
    this.showBadge = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: floatingShadow(context),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(40, 40),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: cs.surface,
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : cs.onSurface.withValues(alpha: 0.06),
            width: 0.5,
          ),
          shape: const CircleBorder(),
          elevation: 0,
        ),
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, size: 20, color: iconColor ?? cs.onSurfaceVariant),
            if (showBadge)
              Positioned(
                top: -1,
                right: -1,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: cs.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 兼容旧名 `MistBackdrop`：v3 是纯色平涂（Scaffold 透明时垫底色）。
class MistBackdrop extends StatelessWidget {
  const MistBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }
}
