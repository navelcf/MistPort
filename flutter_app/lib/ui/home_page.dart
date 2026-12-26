import 'package:material_ui/material_ui.dart';

import '../config.dart';
import 'icons/app_icons.dart';
import 'sheets/appearance_sheet.dart';
import 'sheets/notice_sheet.dart';
import 'sheets/star_unlock_dialog.dart';
import 'tabs/deploy_tab.dart';
import 'tabs/export_tab.dart';
import 'tabs/workbench_tab.dart';
import 'theme/mist_theme.dart';
import 'widgets/floating_dock.dart';
import 'view_model.dart';

/// MistPort 主框架：极简克制顶栏 + 三大专属功能页（节点 / 部署 / 导出）+ 底部悬浮三段胶囊导航坞。
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.vm});
  final AppViewModel vm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final starColor = isDark ? MistPalette.starDark : MistPalette.starLight;
        final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
        final s = vm.s;

        return MistBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: true,
            bottomNavigationBar: FloatingDock(
              currentIndex: vm.currentTab,
              labels: (s.tabNodes, s.tabDeploy, s.tabExport),
              onSelected: vm.setTab,
            ),
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ── 极简顶栏：极简几何品牌徽标 + 3 个不重复全局圆钮 ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Row(
                          children: [
                            const MistBrandMark(size: 36),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        AppConfig.appName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                      ),
                                      const SizedBox(width: 7),
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: vm.isDeployed ? okColor : cs.outline,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    vm.isDeployed ? vm.activeHost! : s.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GlassIconButton(
                              icon: AppIcons.notifications,
                              tooltip: s.tipNotice,
                              showBadge: vm.hasUnreadNotice,
                              onPressed: () => showNoticeSheet(context, vm: vm),
                            ),
                            const SizedBox(width: 8),
                            GlassIconButton(
                              icon: AppIcons.starProject,
                              iconColor: vm.starUnlocked ? starColor : null,
                              tooltip: s.tipStar,
                              onPressed: () => showStarUnlockDialog(context, vm: vm),
                            ),
                            const SizedBox(width: 8),
                            GlassIconButton(
                              icon: AppIcons.theme,
                              tooltip: s.tipAppearance,
                              onPressed: () => showAppearanceSheet(context, vm: vm),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── 主体内容区 ──
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: KeyedSubtree(
                              key: ValueKey('${vm.currentTab}_${vm.lang.name}'),
                              child: switch (vm.currentTab) {
                                0 => WorkbenchTab(vm: vm),
                                1 => DeployTab(vm: vm),
                                _ => ExportTab(vm: vm),
                              },
                            ),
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
      },
    );
  }
}
