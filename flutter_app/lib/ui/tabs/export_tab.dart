import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../../data/node_generator.dart';
import '../../data/proxy_clients.dart';
import '../../data/proxy_import.dart';
import '../../data/url_opener.dart';
import '../icons/app_icons.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';
import '../widgets/fade_slide_in.dart';

/// Tab 3「导出」：一键唤起 Clash 系 App 导入配置（或保存 clash.yaml）。
class ExportTab extends StatelessWidget {
  const ExportTab({super.key, required this.vm});
  final AppViewModel vm;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;
    final res = vm.exportResult;

    if (res == null) {
      return GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isDark
                    ? MistPalette.tileBlueBgDark
                    : MistPalette.tileBlueBgLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                AppIcons.share,
                size: 26,
                color: isDark
                    ? MistPalette.tileBlueFgDark
                    : MistPalette.tileBlueFgLight,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.exportEmptyTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              s.exportEmptySub,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => vm.setTab(1),
              icon: const Icon(AppIcons.uploadToHost, size: 17),
              label: Text(s.goDeployTab),
            ),
          ],
        ),
      );
    }

    final hasSpeed = vm.speedMap.isNotEmpty;
    final okCount = vm.speedMap.values.where((item) => item.ok).length;

    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? MistPalette.tileBlueBgDark
                          : MistPalette.tileBlueBgLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      AppIcons.share,
                      size: 19,
                      color: isDark
                          ? MistPalette.tileBlueFgDark
                          : MistPalette.tileBlueFgLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.exportReady(res.nodes.length),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          '${res.host} · ${res.useTls ? '443 TLS' : '80 HTTP'}',
                          style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hasSpeed && okCount > 0) ...[
                const SizedBox(height: 12),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    s.onlyAvailableTitle,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.onlyAvailableSub(okCount),
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: vm.onlyExportAvailable,
                  onChanged: vm.setOnlyExportAvailable,
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final path = await vm.saveClashYamlFile();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(s.t('已保存：$path', 'Saved: $path')),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.t('保存失败：$e', 'Save failed: $e'))),
                    );
                  }
                },
                icon: const Icon(AppIcons.download, size: 17),
                label: Text(s.saveYaml),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      AppIcons.lock,
                      size: 14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.t(
                        '也可以把 clash.yaml 存下来，在代理软件里手动导入；不过更推荐用下面的一键导入客户端，一键唤起对应软件。',
                        'You can also save clash.yaml and import it manually in your proxy app — but the one-tap clients below are quicker.',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        _ClientImportGrid(vm: vm),
      ],
    );
  }
}

/// 一键导入客户端（机场网站同款 2 列格子）：点哪个就只唤起哪个客户端。
class _ClientImportGrid extends StatefulWidget {
  const _ClientImportGrid({required this.vm});
  final AppViewModel vm;

  @override
  State<_ClientImportGrid> createState() => _ClientImportGridState();
}

class _ClientImportGridState extends State<_ClientImportGrid>
    with WidgetsBindingObserver {
  String? _busy;
  ProxyClientSpec? _pendingSpec;
  bool _didLeaveForImport = false;
  Timer? _fallbackDialogTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _fallbackDialogTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_pendingSpec == null) return;
    // 只认 paused（真正完全切走），绝不认 inactive：
    // Clash Meta 的 ExternalControlActivity 是透明跳板页，打开瞬间只触发 inactive；
    // 若在 inactive -> resumed 时抢先弹 Dialog，会把焦点抢回 MistPort 导致配置页被压在后台。
    if (state == AppLifecycleState.paused) {
      _didLeaveForImport = true;
      _fallbackDialogTimer?.cancel();
      return;
    }
    if (state == AppLifecycleState.resumed && _didLeaveForImport) {
      final spec = _pendingSpec!;
      _pendingSpec = null;
      _didLeaveForImport = false;
      _fallbackDialogTimer?.cancel();
      if (mounted) {
        unawaited(_showImportResultDialog(spec, leftApp: true));
      }
    }
  }

  Future<void> _showImportResultDialog(
    ProxyClientSpec spec, {
    required bool leftApp,
  }) async {
    final vm = widget.vm;
    final s = vm.s;
    final isAndroidClashMeta = !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        spec.id == 'clashmeta';
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final dcs = Theme.of(ctx).colorScheme;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
          constraints: const BoxConstraints(minWidth: 290, maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: okColor.withValues(alpha: 0.14),
                    ),
                    child: Icon(AppIcons.done, color: okColor, size: 28),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  leftApp
                      ? s.t('已发送至 ${spec.label}', 'Sent to ${spec.label}')
                      : s.t('已发出跳转请求 · ${spec.label}', 'Import Sent · ${spec.label}'),
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  isAndroidClashMeta
                      ? (leftApp
                          ? s.t(
                              '导入保存并启动后，请在 Clash「代理」页点右上角小闪电测速，选择有延迟的可用节点。若保存报 EOF，请将 MistPort 省电策略设为「无限制」并关闭当前 VPN 重试。',
                              'After saving, tap the lightning icon in Clash Proxies to test and pick a working node. If Save reports EOF, set MistPort battery policy to "Unrestricted" and disable active VPN first.',
                            )
                          : s.t(
                              '配置已经发送过去了：若未自动跳转，请手动切回 Clash Meta 点右上角保存；保存后在「代理」页点右上角小闪电测速，选择有延迟的可用节点即可。',
                              'Config has already been sent: switch to Clash Meta manually and tap Save, then tap the lightning icon in Proxies to test and pick a working node.',
                            ))
                      : s.t(
                          '已向 ${spec.label} 发送配置导入。如果觉得 MistPort 好用，欢迎去 GitHub 点一颗免费 Star 支持一下！',
                          'Sent your config to ${spec.label}. Enjoying MistPort? Give us a Star on GitHub!',
                        ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: dcs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                if (isAndroidClashMeta) ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      try {
                        final path = await vm.saveClashYamlFile();
                        if (mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(s.t('已保存：$path', 'Saved: $path')),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.t('保存失败：$e', 'Save failed: $e')),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(AppIcons.download, size: 16),
                    label: Text(s.saveYaml),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          openExternalUrl(
                            AppConfig.githubRepoUrl,
                            allowedHosts: const {'github.com'},
                          );
                        },
                        child: Text(s.t('去点 Star', 'Star on GitHub')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(s.t('知道了', 'Done')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _open(ProxyClientSpec spec) async {
    if (_busy != null) return;
    final vm = widget.vm;
    final s = vm.s;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    void toast(String text, {SnackBarAction? action}) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 6),
          action: action,
        ),
      );
    }

    if (!_runsHere(spec)) {
      toast(
        s.t(
          '${spec.label} 是 ${_platformNames(spec, vm)} 上的客户端，这台设备是${_hereLabel(vm)}；请改用带对应图标的客户端，或保存 clash.yaml。',
          '${spec.label} runs on ${_platformNames(spec, vm)}; this device is ${_hereLabel(vm)}. Use a matching client or save clash.yaml.',
        ),
      );
      return;
    }
    final res = vm.exportResult;
    if (res == null) return;

    setState(() => _busy = spec.id);
    final result = await importProfileToClient(
      client: spec.id,
      clashYaml: res.clashYaml,
      vlessSub: base64Encode(utf8.encode(res.vlessAll)),
      singBoxJson: buildSingBoxJson(res.nodes, userUuid: res.uuid),
    );
    if (!mounted) return;
    setState(() => _busy = null);

    if (result.ok) {
      vm.markExported();
      final isDesktop = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.linux);
      if (isDesktop) {
        unawaited(_showImportResultDialog(spec, leftApp: true));
        return;
      }
      // 移动端：绝对不在跳转过程中弹模态 Dialog 抢窗口焦点（特别是 Clash Meta 冷启动透明跳板需要 ~0.5s）；
      // 等用户切去代理客户端保存完再回到 MistPort（paused -> resumed）后再优雅展示提示。
      _pendingSpec = spec;
      _didLeaveForImport = false;
      _fallbackDialogTimer?.cancel();
      _fallbackDialogTimer = Timer(const Duration(seconds: 4), () {
        if (!mounted || _pendingSpec == null || _didLeaveForImport) return;
        final pending = _pendingSpec!;
        _pendingSpec = null;
        toast(
          s.t(
            '已向 ${pending.label} 发送配置；若未自动切过去，请手动切到 ${pending.label} 点右上角保存，或用上方「保存 clash.yaml」。',
            'Config sent to ${pending.label}. If it did not come to the foreground, switch to ${pending.label} and save, or use "Save clash.yaml".',
          ),
        );
      });
      return;
    }

    final msg = switch (result.message) {
      'not-android' => s.t(
          '${spec.label} 在当前系统暂不支持一键唤起，请用「保存 clash.yaml」导入。',
          'One-tap import is not available on this OS yet; use "Save clash.yaml" instead.',
        ),
      'no-app' => s.t(
          '没唤起 ${spec.label}（可能未安装，或系统没把它注册为该链接的打开方式）。装好后点这里，或改用「保存 clash.yaml」。',
          '${spec.label} could not be opened (not installed, or it does not register this link). Install it, or use "Save clash.yaml".',
        ),
      'server-failed' => s.t(
          '本机临时订阅服务启动失败，请改用「保存 clash.yaml」。',
          'Could not start the local loopback server; use "Save clash.yaml".',
        ),
      _ => s.t(
          '唤起 ${spec.label} 失败，请改用「保存 clash.yaml」。',
          'Could not open ${spec.label}; use "Save clash.yaml".',
        ),
    };
    toast(msg);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.vm.s;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(
                icon: AppIcons.uploadToHost,
                color: isDark
                    ? const Color(0xFFB8ABD2)
                    : const Color(0xFF6A5A8C),
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('一键导入客户端', 'One-tap import to your client'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.t(
                        '点哪个只唤起哪个，导入前建议先关闭当前 VPN。图标标明支持平台。',
                        'Only the tapped app opens (turn off active VPN first). Badges show supported platforms.',
                      ),
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final spec in _orderedClients())
                _ClientTile(
                  vm: widget.vm,
                  spec: spec,
                  busy: _busy == spec.id,
                  disabled: _busy != null && _busy != spec.id,
                  onTap: () => _open(spec),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.7),
                width: 0.75,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    AppIcons.tip,
                    size: 15,
                    color: isDark ? MistPalette.warnDark : MistPalette.warnLight,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t(
                      '导入 Clash Meta 小贴士：\n'
                      '1. 导入前建议先将 Clash Meta 放在后台，并把 MistPort 省电策略改为「无限制」防后台断连；若未自动跳转，直接手动切回 Clash Meta 即可，配置已经发送过去了。\n'
                      '2. 保存并启动后，请在 Clash「代理」页点右上角小闪电再测一次速，选择有延迟的可用节点即可。',
                      'Clash Meta tips:\n'
                      '1. Keep Clash Meta in the background and set MistPort battery policy to "Unrestricted". If it does not auto-switch, switch to Clash Meta manually — the config has already been sent.\n'
                      '2. After saving, tap the lightning icon in Clash Proxies to test again and pick a working node with latency.',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.48,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  AppIcons.tip,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.t(
                    'iPhone / iPad 暂不支持一键唤起：请用上方「保存 clash.yaml」导出配置文件，再到 iOS 客户端里手动导入。',
                    'iPhone / iPad: one-tap import is unavailable — save clash.yaml above and import the file in your iOS client.',
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 单个客户端格子：客户端真实图标 + 平台小图标/文字（安卓 / 电脑 / 鸿蒙），
/// 不适用于当前设备的格子变淡（仍可点，点了会说明原因）。
class _ClientTile extends StatelessWidget {
  const _ClientTile({
    required this.vm,
    required this.spec,
    required this.busy,
    required this.disabled,
    required this.onTap,
  });

  final AppViewModel vm;
  final ProxyClientSpec spec;
  final bool busy;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final supported = _runsHere(spec);
    final marks = _platformMarks(spec, isDark);

    return Opacity(
      opacity: disabled ? 0.45 : (supported ? 1 : 0.62),
      child: Material(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF3F4F6),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFECEDF0),
            width: 0.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled || busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Center(
              child: busy
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.primary,
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRSuperellipse(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.asset(
                              spec.logoAsset,
                              width: 32,
                              height: 32,
                              fit: BoxFit.cover,
                              cacheWidth: 128,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                spec.label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final m in marks) ...[
                                    Icon(m.icon, size: 13, color: m.color),
                                    const SizedBox(width: 3),
                                  ],
                                  const SizedBox(width: 1),
                                  Text(
                                    _platformShort(spec, vm),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _PlatformMark = ({IconData icon, Color color});

List<_PlatformMark> _platformMarks(ProxyClientSpec spec, bool isDark) {
  final marks = <_PlatformMark>[];
  final p = spec.platforms;
  if (p.contains(ClientOs.android)) {
    marks.add((
      icon: Icons.android,
      color: isDark ? MistPalette.okDark : MistPalette.okLight,
    ));
  }
  if (p.contains(ClientOs.windows) ||
      p.contains(ClientOs.macos) ||
      p.contains(ClientOs.linux)) {
    marks.add((
      icon: Icons.desktop_windows,
      color: isDark ? MistPalette.tileBlueFgDark : MistPalette.tileBlueFgLight,
    ));
  }
  if (p.contains(ClientOs.harmony)) {
    marks.add((
      icon: Icons.smartphone,
      color: isDark ? MistPalette.tileAmberFgDark : MistPalette.tileAmberFgLight,
    ));
  }
  return marks;
}

ClientOs? _currentClientOs() {
  if (kIsWeb) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => ClientOs.android,
    TargetPlatform.iOS => null,
    TargetPlatform.windows => ClientOs.windows,
    TargetPlatform.macOS => ClientOs.macos,
    TargetPlatform.linux => ClientOs.linux,
    _ => null,
  };
}

bool _runsHere(ProxyClientSpec spec) {
  final here = _currentClientOs();
  return here == null || spec.platforms.contains(here);
}

/// 当前设备在界面上的称呼。
String _hereLabel(AppViewModel vm) {
  final s = vm.s;
  if (kIsWeb) return s.t('浏览器预览', 'a browser preview');
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => s.t('安卓设备', 'Android'),
    TargetPlatform.iOS => s.t('iPhone / iPad', 'iPhone / iPad'),
    TargetPlatform.windows => s.t('Windows 电脑', 'Windows PC'),
    TargetPlatform.macOS => s.t('Mac 电脑', 'Mac'),
    TargetPlatform.linux => s.t('Linux 电脑', 'Linux PC'),
    _ => s.t('当前设备', 'this device'),
  };
}

/// 格子下方的紧凑平台名：安卓 · 电脑。
String _platformShort(ProxyClientSpec spec, AppViewModel vm) {
  final s = vm.s;
  final p = spec.platforms;
  final names = <String>[];
  if (p.contains(ClientOs.android)) names.add(s.t('安卓', 'Android'));
  if (p.contains(ClientOs.windows) ||
      p.contains(ClientOs.macos) ||
      p.contains(ClientOs.linux)) {
    names.add(s.t('电脑', 'PC'));
  }
  if (p.contains(ClientOs.harmony)) names.add(s.t('鸿蒙', 'HarmonyOS'));
  return names.join(' · ');
}

/// 提示文案用的完整平台名：安卓、电脑（Windows/macOS/Linux）。
String _platformNames(ProxyClientSpec spec, AppViewModel vm) {
  final s = vm.s;
  final p = spec.platforms;
  final names = <String>[];
  if (p.contains(ClientOs.android)) names.add(s.t('安卓', 'Android'));
  if (p.contains(ClientOs.windows) ||
      p.contains(ClientOs.macos) ||
      p.contains(ClientOs.linux)) {
    final desktops = <String>[
      if (p.contains(ClientOs.windows)) 'Windows',
      if (p.contains(ClientOs.macos)) 'macOS',
      if (p.contains(ClientOs.linux)) 'Linux',
    ];
    names.add('${s.t('电脑', 'PC')}（${desktops.join('/')}）');
  }
  if (p.contains(ClientOs.harmony)) names.add(s.t('鸿蒙', 'HarmonyOS'));
  return names.join(s.t('、', ', '));
}

/// 本机可用的客户端排前面，其次电脑端，最后才是仅其他平台的（iOS / 鸿蒙）。
List<ProxyClientSpec> _orderedClients() {
  final here = _currentClientOs();
  int rank(ProxyClientSpec spec) {
    if (here != null && spec.platforms.contains(here)) return 0;
    if (spec.platforms.any(
      (os) =>
          os == ClientOs.windows ||
          os == ClientOs.macos ||
          os == ClientOs.linux,
    )) {
      return 1;
    }
    return 2;
  }

  final indexed = proxyClients.asMap().entries.toList()
    ..sort((a, b) {
      final byRank = rank(a.value).compareTo(rank(b.value));
      return byRank != 0 ? byRank : a.key.compareTo(b.key);
    });
  return [for (final entry in indexed) entry.value];
}
