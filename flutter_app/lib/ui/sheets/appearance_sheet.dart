import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';

/// 外观与语言弹层：浅色 / 深色 / 跟随系统 + 6 套主色 + 中英文。
Future<void> showAppearanceSheet(
  BuildContext context, {
  required AppViewModel vm,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final s = vm.s;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.appearanceTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 18),
                  Text(s.brightnessLabel, style: _sectionStyle(context)),
                  const SizedBox(height: 8),
                  SegmentedSelector(
                    index: switch (vm.themeMode) {
                      ThemeMode.light => 0,
                      ThemeMode.dark => 1,
                      ThemeMode.system => 2,
                    },
                    labels: [s.modeLight, s.modeDark, s.modeSystem],
                    onChanged: (i) => vm.setThemeMode(
                      [ThemeMode.light, ThemeMode.dark, ThemeMode.system][i],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(s.paletteLabel, style: _sectionStyle(context)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in MistPreset.all)
                        _PresetSwatch(
                          preset: p,
                          selected: vm.preset.id == p.id,
                          isEn: s.isEn,
                          onTap: () => vm.setPreset(p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(s.languageLabel, style: _sectionStyle(context)),
                  const SizedBox(height: 8),
                  SegmentedSelector(
                    index: switch (vm.lang) {
                      AppLang.system => 0,
                      AppLang.zh => 1,
                      AppLang.en => 2,
                    },
                    labels: [s.langSystem, '简体中文', 'English'],
                    onChanged: (i) => vm.setLang(
                      [AppLang.system, AppLang.zh, AppLang.en][i],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

TextStyle _sectionStyle(BuildContext context) {
  final cs = Theme.of(context).colorScheme;
  return TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: cs.onSurfaceVariant,
  );
}

class _PresetSwatch extends StatelessWidget {
  const _PresetSwatch({
    required this.preset,
    required this.selected,
    required this.isEn,
    required this.onTap,
  });

  final MistPreset preset;
  final bool selected;
  final bool isEn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? preset.primaryDark : preset.primaryLight;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          color: selected ? cs.primaryContainer : cs.surface,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? cs.primary : cs.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Text(
              preset.label(isEn),
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
