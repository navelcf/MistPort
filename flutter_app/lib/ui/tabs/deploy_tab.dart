import 'package:material_ui/material_ui.dart';

import '../icons/app_icons.dart';
import '../widgets/fade_slide_in.dart';

import '../pages/token_guide_page.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';

/// Tab 2「部署」：全局唯一的 Cloudflare 一键部署 / 导入已有节点中心（支持中英双语）。
class DeployTab extends StatefulWidget {
  const DeployTab({super.key, required this.vm});
  final AppViewModel vm;

  @override
  State<DeployTab> createState() => _DeployTabState();
}

class _DeployTabState extends State<DeployTab> {
  int _mode = 0;
  bool _obscureToken = true;

  late final TextEditingController _tokenCtrl;
  late final TextEditingController _accountIdCtrl;
  late final TextEditingController _scriptCtrl;
  late final TextEditingController _uuidCtrl;
  late final TextEditingController _prefixCtrl;
  late final TextEditingController _proxyIpCtrl;

  late final TextEditingController _existingHostCtrl;
  late final TextEditingController _existingUuidCtrl;
  bool _existingTls = false;

  @override
  void initState() {
    super.initState();
    final vm = widget.vm;
    _tokenCtrl = TextEditingController(text: vm.apiToken);
    _accountIdCtrl = TextEditingController(text: vm.manualAccountId);
    _scriptCtrl = TextEditingController(text: vm.scriptName);
    _uuidCtrl = TextEditingController(text: vm.userUuid);
    _prefixCtrl = TextEditingController(text: vm.subdomainPrefix);
    _proxyIpCtrl = TextEditingController(text: vm.proxyIp);

    _existingHostCtrl = TextEditingController(text: vm.activeHost ?? '');
    _existingUuidCtrl = TextEditingController(text: vm.activeUuid ?? '');
    _existingTls = vm.activeUseTls;
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    _accountIdCtrl.dispose();
    _scriptCtrl.dispose();
    _uuidCtrl.dispose();
    _prefixCtrl.dispose();
    _proxyIpCtrl.dispose();
    _existingHostCtrl.dispose();
    _existingUuidCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;
    if (_uuidCtrl.text != vm.userUuid) {
      _uuidCtrl.text = vm.userUuid;
    }
    final acc = vm.currentAccount;
    final zones = acc?.zones ?? const [];

    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CapsuleSwitch(
          index: _mode,
          labels: [s.deployToCf, s.importExisting],
          onChanged: (i) => setState(() => _mode = i),
        ),
        const SizedBox(height: 14),

        if (_mode == 1)
          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.importTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.importSub,
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _existingHostCtrl,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: s.nodeDomain,
                    hintText: 'edge.yourname.workers.dev / node.example.com',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _existingUuidCtrl,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: s.uuidLabel,
                    hintText: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.enableTls),
                  subtitle: Text(s.tlsSub),
                  value: _existingTls,
                  onChanged: (v) => setState(() => _existingTls = v),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    final h = _existingHostCtrl.text.trim();
                    final u = _existingUuidCtrl.text.trim();
                    if (h.isEmpty || u.isEmpty) return;
                    vm.connectExistingNode(host: h, uuid: u, tls: _existingTls);
                    vm.setTab(0);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.t('已接入节点：$h', 'Connected: $h')),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(AppIcons.done, size: 18),
                  label: Text(s.importBtn),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              ],
            ),
          )
        else ...[
          GlassCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => TokenGuidePage(s: s)),
            ),
            child: Row(
              children: [
                Icon(
                  AppIcons.tip,
                  size: 19,
                  color: isDark ? MistPalette.warnDark : MistPalette.warnLight,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.tokenGuideBanner,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
                Icon(AppIcons.disclosure, size: 19, color: cs.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(height: 14),

          GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.step1Connect,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _tokenCtrl,
                  obscureText: _obscureToken,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: 'Cloudflare API Token *',
                    hintText: s.tokenHint,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureToken
                            ? AppIcons.showSecret
                            : AppIcons.hideSecret,
                      ),
                      onPressed: () => setState(() => _obscureToken = !_obscureToken),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _accountIdCtrl,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: s.accountIdOpt),
                ),
                if (vm.inspectError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      vm.inspectError!,
                      style: TextStyle(color: cs.onErrorContainer, fontSize: 13),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: vm.isInspecting
                      ? null
                      : () {
                          vm.apiToken = _tokenCtrl.text.trim();
                          vm.manualAccountId = _accountIdCtrl.text.trim();
                          vm.inspectAccount();
                        },
                  icon: vm.isInspecting
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.onPrimary,
                          ),
                        )
                      : const Icon(AppIcons.cloud, size: 18),
                  label: Text(vm.isInspecting ? s.readingAccount : s.readAccount),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              ],
            ),
          ),

          if (vm.accounts.isNotEmpty) ...[
            const SizedBox(height: 14),
            GlassCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.step2Params,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: acc?.id,
                    decoration: InputDecoration(labelText: s.cfAccount),
                    items: [
                      for (final a in vm.accounts)
                        DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            a.workersSubdomain.isNotEmpty
                                ? '${a.name} (${a.workersSubdomain}.workers.dev)'
                                : a.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) vm.selectAccount(v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _scriptCtrl,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: s.workerName,
                      helperText: s.workerNameHelp,
                    ),
                    onChanged: (v) => vm.scriptName = v.trim(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _uuidCtrl,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: s.uuidLabel,
                      suffixIcon: IconButton(
                        icon: const Icon(AppIcons.refresh, size: 19),
                        onPressed: () {
                          vm.regenerateUuid();
                          _uuidCtrl.text = vm.userUuid;
                        },
                      ),
                    ),
                    onChanged: (v) => vm.userUuid = v.trim(),
                  ),
                  const SizedBox(height: 14),
                  _CapsuleSwitch(
                    index: vm.domainMode == DomainMode.custom ? 0 : 1,
                    labels: [s.customDomainMode, s.freeWorkersMode],
                    onChanged: (i) => vm.setDomainMode(
                      i == 0 ? DomainMode.custom : DomainMode.workersDev,
                    ),
                  ),
                  if (vm.domainMode == DomainMode.custom && zones.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _prefixCtrl,
                            autocorrect: false,
                            decoration: InputDecoration(labelText: s.subPrefix),
                            onChanged: (v) {
                              vm.subdomainPrefix = v.trim();
                              setState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            initialValue: vm.currentZone?.id,
                            decoration: InputDecoration(labelText: s.rootZone),
                            items: [
                              for (final z in zones)
                                DropdownMenuItem(value: z.id, child: Text(z.name)),
                            ],
                            onChanged: vm.setZone,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.enableTls),
                    subtitle: Text(s.tlsSub),
                    value: vm.useTls,
                    onChanged: vm.setUseTls,
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _proxyIpCtrl,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: s.proxyIpLabel,
                      hintText: s.proxyIpHint,
                    ),
                    onChanged: (v) => vm.proxyIp = v.trim(),
                  ),
                  if (vm.deployError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        vm.deployError!,
                        style: TextStyle(color: cs.onErrorContainer, fontSize: 13),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: vm.isDeploying
                        ? null
                        : () async {
                            vm.apiToken = _tokenCtrl.text.trim();
                            vm.scriptName = _scriptCtrl.text.trim();
                            vm.userUuid = _uuidCtrl.text.trim();
                            vm.subdomainPrefix = _prefixCtrl.text.trim();
                            vm.proxyIp = _proxyIpCtrl.text.trim();
                            final ok = await vm.deploy();
                            if (ok && context.mounted) {
                              vm.setTab(0);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    s.t('部署成功！节点：${vm.activeHost}', 'Deployed: ${vm.activeHost}'),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                    icon: vm.isDeploying
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: cs.onPrimary,
                            ),
                          )
                        : const Icon(AppIcons.uploadToHost, size: 18),
                    label: Text(vm.isDeploying ? s.deploying : s.deployNow),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _CapsuleSwitch extends StatelessWidget {
  const _CapsuleSwitch({
    required this.index,
    required this.labels,
    required this.onChanged,
  });

  final int index;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: isDark ? const Color(0xFF1E222C) : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: isDark ? MistPalette.ruleDark : MistPalette.ruleLight,
            width: 0.9,
          ),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: index == i ? cs.primary : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: index == i ? cs.onPrimary : cs.onSurfaceVariant,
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
