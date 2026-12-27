import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../icons/app_icons.dart';
import '../pages/custom_domain_guide_page.dart';
import '../pages/token_guide_page.dart';
import '../theme/mist_theme.dart';
import '../view_model.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/quota_widgets.dart';

/// Tab 2「部署」：Cloudflare 多账号与 MistPort 节点管理台（支持新建、原地修改、删除、多账号去重切换，以及底部无 Token 手动接入）。
class DeployTab extends StatefulWidget {
  const DeployTab({super.key, required this.vm});
  final AppViewModel vm;

  @override
  State<DeployTab> createState() => _DeployTabState();
}

class _DeployTabState extends State<DeployTab> {
  bool _obscureToken = true;
  final _tokenCtrl = TextEditingController();
  final _accountIdCtrl = TextEditingController();

  late final TextEditingController _scriptCtrl;
  late final TextEditingController _uuidCtrl;
  late final TextEditingController _prefixCtrl;
  late final TextEditingController _proxyIpCtrl;

  String? _lastEditorKey;

  @override
  void initState() {
    super.initState();
    final vm = widget.vm;
    _scriptCtrl = TextEditingController(text: vm.scriptName);
    _uuidCtrl = TextEditingController(text: vm.userUuid);
    _prefixCtrl = TextEditingController(text: vm.subdomainPrefix);
    _proxyIpCtrl = TextEditingController(text: vm.proxyIp);
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    _accountIdCtrl.dispose();
    _scriptCtrl.dispose();
    _uuidCtrl.dispose();
    _prefixCtrl.dispose();
    _proxyIpCtrl.dispose();
    super.dispose();
  }

  void _syncEditorControllers(AppViewModel vm) {
    final key = '${vm.showWorkerEditor}|${vm.editingWorkerName ?? ''}|${vm.selectedAccountId ?? ''}';
    if (_lastEditorKey != key) {
      _lastEditorKey = key;
      _scriptCtrl.text = vm.scriptName;
      _uuidCtrl.text = vm.userUuid;
      _prefixCtrl.text = vm.subdomainPrefix;
      _proxyIpCtrl.text = vm.proxyIp;
    } else if (_uuidCtrl.text != vm.userUuid) {
      _uuidCtrl.text = vm.userUuid;
    }
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _showAddAccountDialog(BuildContext context) async {
    final vm = widget.vm;
    final s = vm.s;
    final tokenCtrl = TextEditingController();
    final accIdCtrl = TextEditingController();
    var obscure = true;
    String? dialogError;
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final cs = Theme.of(ctx).colorScheme;
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            constraints: const BoxConstraints(minWidth: 300, maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.addAccountTitle,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.addAccountSub,
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: tokenCtrl,
                    obscureText: obscure,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'Cloudflare API Token *',
                      hintText: s.tokenHint,
                      suffixIcon: IconButton(
                        icon: Icon(obscure ? AppIcons.showSecret : AppIcons.hideSecret),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: accIdCtrl,
                    autocorrect: false,
                    decoration: InputDecoration(labelText: s.accountIdOpt),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 10),
                    Text(dialogError!, style: TextStyle(color: cs.error, fontSize: 12.5)),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
                        child: Text(s.cancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: submitting
                            ? null
                            : () async {
                                setDialogState(() {
                                  submitting = true;
                                  dialogError = null;
                                });
                                final res = await vm.addOrUpdateCfAccount(
                                  tokenCtrl.text,
                                  manualAccountId: accIdCtrl.text,
                                );
                                if (!ctx.mounted) return;
                                if (res.ok) {
                                  Navigator.of(ctx).pop();
                                  if (context.mounted) _toast(context, res.message);
                                } else {
                                  setDialogState(() {
                                    submitting = false;
                                    dialogError = res.message;
                                  });
                                }
                              },
                        icon: submitting
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: cs.onPrimary,
                                ),
                              )
                            : const Icon(AppIcons.cloud, size: 17),
                        label: Text(submitting ? s.readingAccount : s.connectAccountBtn),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    tokenCtrl.dispose();
    accIdCtrl.dispose();
  }

  Future<void> _showManualImportDialog(BuildContext context) async {
    final vm = widget.vm;
    final s = vm.s;
    final hostCtrl = TextEditingController(text: vm.activeHost ?? '');
    final uuidCtrl = TextEditingController(text: vm.activeUuid ?? '');
    var useTls = vm.activeUseTls;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final cs = Theme.of(ctx).colorScheme;
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            constraints: const BoxConstraints(minWidth: 300, maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.importTitle,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.manualImportNote,
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: hostCtrl,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: s.nodeDomain,
                      hintText: 'edge.yourname.workers.dev / node.example.com',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: uuidCtrl,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: s.uuidLabel,
                      hintText: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.enableTls),
                    subtitle: Text(s.tlsSub),
                    value: useTls,
                    onChanged: (v) => setDialogState(() => useTls = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(s.cancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () {
                          final h = hostCtrl.text.trim();
                          final u = uuidCtrl.text.trim();
                          if (h.isEmpty || u.isEmpty) return;
                          vm.connectExistingNode(host: h, uuid: u, tls: useTls);
                          Navigator.of(ctx).pop();
                          vm.setTab(0);
                          if (context.mounted) {
                            _toast(context, s.t('已接入节点：$h', 'Connected: $h'));
                          }
                        },
                        icon: const Icon(AppIcons.done, size: 17),
                        label: Text(s.importBtn),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    hostCtrl.dispose();
    uuidCtrl.dispose();
  }

  Future<void> _confirmDeleteWorker(BuildContext context, CfWorkerItem item) async {
    final vm = widget.vm;
    final s = vm.s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteWorkerConfirmTitle),
        content: Text(s.deleteWorkerConfirmBody(item.scriptName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.deleteWorkerTip),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await vm.deleteWorker(item);
    if (!context.mounted) return;
    if (ok) {
      _toast(context, s.t('已删除节点：${item.scriptName}', 'Deleted: ${item.scriptName}'));
    }
  }

  Future<void> _confirmRemoveAccount(BuildContext context, SavedCfAccount acc) async {
    final vm = widget.vm;
    final s = vm.s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.removeAccountConfirmTitle),
        content: Text(s.removeAccountConfirmBody(acc.accountName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.removeAccountBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await vm.removeSavedAccount(acc.accountId);
    if (context.mounted) {
      _toast(context, s.t('已移除本机保存的账号', 'Removed saved account'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;
    _syncEditorControllers(vm);

    final activeAcc = vm.currentSavedAccount;

    return StaggeredColumn(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activeAcc == null) ...[
          // ── 纯新用户 / 未连接账号态 ──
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
                  s.addAccountTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.addAccountSub,
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.45),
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
                        _obscureToken ? AppIcons.showSecret : AppIcons.hideSecret,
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
                      : () async {
                          final res = await vm.addOrUpdateCfAccount(
                            _tokenCtrl.text,
                            manualAccountId: _accountIdCtrl.text,
                          );
                          if (!context.mounted) return;
                          if (res.ok) {
                            _tokenCtrl.clear();
                            _accountIdCtrl.clear();
                            _toast(context, res.message);
                          }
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
                  label: Text(vm.isInspecting ? s.readingAccount : s.connectAccountBtn),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              ],
            ),
          ),
        ] else ...[
          // ── 已连接账号态：多账号切换卡 + MistPort 节点管理 / 新建与原地修改 ──
          _buildAccountsCard(context, activeAcc),
          const SizedBox(height: 14),
          if (vm.showWorkerEditor)
            _buildWorkerEditorCard(context, activeAcc)
          else
            _buildWorkersListCard(context, activeAcc),
        ],

        // ── 底部极低调入口：照顾无 CF Token、他人分享节点的用户（只读接入，不能改删） ──
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: () => _showManualImportDialog(context),
            style: TextButton.styleFrom(
              foregroundColor: cs.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.manualImportFooter,
                  style: const TextStyle(fontSize: 12.5),
                ),
                const SizedBox(width: 2),
                const Icon(AppIcons.disclosure, size: 15),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountsCard(BuildContext context, SavedCfAccount activeAcc) {
    final vm = widget.vm;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDark
                      ? MistPalette.tileBlueBgDark
                      : MistPalette.tileBlueBgLight,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  AppIcons.cloud,
                  size: 16,
                  color: isDark
                      ? MistPalette.tileBlueFgDark
                      : MistPalette.tileBlueFgLight,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  s.cfAccountsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              IconButton(
                tooltip: s.t('刷新全部账号额度', 'Refresh Account Quotas'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                visualDensity: VisualDensity.compact,
                icon: vm.loadingQuotaIds.isNotEmpty
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 1.8),
                      )
                    : const Icon(AppIcons.refresh, size: 17),
                onPressed: vm.loadingQuotaIds.isNotEmpty
                    ? null
                    : () => vm.refreshAllAccountQuotas(),
              ),
              IconButton(
                tooltip: s.tokenGuideBanner,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  AppIcons.tip,
                  size: 17,
                  color: isDark ? MistPalette.warnDark : MistPalette.warnLight,
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => TokenGuidePage(s: s)),
                ),
              ),
              const SizedBox(width: 4),
              OutlinedButton.icon(
                onPressed: () => _showAddAccountDialog(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(AppIcons.add, size: 15),
                label: Text(
                  s.addAccountBtn,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (vm.savedAccounts.length == 1)
            _AccountQuotaCard(
              account: vm.savedAccounts.first,
              quota: vm.accountQuotas[vm.savedAccounts.first.accountId],
              loading: vm.loadingQuotaIds.contains(vm.savedAccounts.first.accountId),
              selected: true,
              fullWidth: true,
              s: s,
              onTap: () => vm.selectSavedAccount(vm.savedAccounts.first.accountId),
              onTapPermissionHint: () =>
                  showAnalyticsPermissionGuideDialog(context, s: s),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < vm.savedAccounts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    _AccountQuotaCard(
                      account: vm.savedAccounts[i],
                      quota: vm.accountQuotas[vm.savedAccounts[i].accountId],
                      loading: vm.loadingQuotaIds
                          .contains(vm.savedAccounts[i].accountId),
                      selected: vm.savedAccounts[i].accountId == activeAcc.accountId,
                      fullWidth: false,
                      s: s,
                      onTap: () =>
                          vm.selectSavedAccount(vm.savedAccounts[i].accountId),
                      onTapPermissionHint: () =>
                          showAnalyticsPermissionGuideDialog(context, s: s),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  activeAcc.workersSubdomain.isNotEmpty
                      ? '${activeAcc.workersSubdomain}.workers.dev · ${activeAcc.zones.length} ${s.t("个域名", "zone(s)")}'
                      : '${activeAcc.zones.length} ${s.t("个托管域名", "zone(s)")}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ),
              TextButton(
                onPressed: () => _confirmRemoveAccount(context, activeAcc),
                style: TextButton.styleFrom(
                  foregroundColor: cs.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  s.removeAccountBtn,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWorkersListCard(BuildContext context, SavedCfAccount activeAcc) {
    final vm = widget.vm;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final okColor = isDark ? MistPalette.okDark : MistPalette.okLight;
    final s = vm.s;
    final workers = activeAcc.workers;

    return GlassCard(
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
                      ? MistPalette.tileGreenBgDark
                      : MistPalette.tileGreenBgLight,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  AppIcons.workspace,
                  size: 17,
                  color: isDark
                      ? MistPalette.tileGreenFgDark
                      : MistPalette.tileGreenFgLight,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        s.myWorkersTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: cs.secondary.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${workers.length}',
                        style: TextStyle(
                          color: cs.secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: s.t('刷新节点列表', 'Refresh Workers'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                visualDensity: VisualDensity.compact,
                onPressed: vm.isLoadingWorkers
                    ? null
                    : () => vm.refreshAccountWorkers(),
                icon: vm.isLoadingWorkers
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(AppIcons.refresh, size: 18),
              ),
              FilledButton.icon(
                onPressed: vm.startCreateWorker,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(AppIcons.add, size: 15),
                label: Text(
                  s.newWorkerBtn,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (vm.workersError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                vm.workersError!,
                style: TextStyle(color: cs.onErrorContainer, fontSize: 12.5),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (vm.isLoadingWorkers && workers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.loadingWorkers,
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else if (workers.isEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF23262C) : const Color(0xFFF6F7F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : const Color(0xFFECEDF0),
                  width: 0.6,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.emptyWorkersTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.emptyWorkersSub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: vm.startCreateWorker,
                    icon: const Icon(AppIcons.uploadToHost, size: 17),
                    label: Text(s.createFirstWorkerBtn),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < workers.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final item = workers[i];
                  final isActive = _isCurrentActiveWorker(vm, item);
                  final dispHost = isActive && (vm.activeHost?.isNotEmpty ?? false)
                      ? vm.activeHost!
                      : item.preferredHost;
                  final dispTls = isActive ? vm.activeUseTls : item.useTls;
                  final quota = vm.accountQuotas[activeAcc.accountId];
                  final metrics = quota != null && quota.ok
                      ? quota.byScript[item.scriptName]
                      : null;
                  return _WorkerRowCard(
                    item: item,
                    isActive: isActive,
                    displayHost: dispHost,
                    displayUseTls: dispTls,
                    metrics: metrics,
                    isDeleting: vm.deletingWorkerName == item.scriptName,
                    okColor: okColor,
                    s: s,
                    onInspect: () => showWorkerMetricsSheet(
                      context,
                      item: item,
                      displayHost: dispHost,
                      displayUseTls: dispTls,
                      isActive: isActive,
                      quota: quota,
                      s: s,
                      onUse: () {
                        vm.useWorker(item);
                        _toast(
                          context,
                          s.t('已切换节点：${item.preferredHost}', 'Switched to ${item.preferredHost}'),
                        );
                      },
                      onEdit: () => vm.startEditWorker(item),
                    ),
                    onUse: () {
                      vm.useWorker(item);
                      _toast(
                        context,
                        s.t('已切换节点：${item.preferredHost}', 'Switched to ${item.preferredHost}'),
                      );
                    },
                    onEdit: () => vm.startEditWorker(item),
                    onDelete: () => _confirmDeleteWorker(context, item),
                  );
                },
              ),
            ],
        ],
      ),
    );
  }

  bool _isCurrentActiveWorker(AppViewModel vm, CfWorkerItem item) {
    final cur = vm.activeHost?.toLowerCase();
    if (cur == null || cur.isEmpty) return false;
    if (item.workersDevHost.toLowerCase() == cur) return true;
    return item.customDomains.any((d) => d.toLowerCase() == cur);
  }

  Widget _buildWorkerEditorCard(BuildContext context, SavedCfAccount activeAcc) {
    final vm = widget.vm;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = vm.s;
    final zones = activeAcc.zones;
    final isEditing = vm.editingWorkerName != null;

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: vm.closeWorkerEditor,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.back, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        s.backToWorkers,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isEditing ? s.editWorkerHeader(vm.editingWorkerName!) : s.createWorkerHeader,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _scriptCtrl,
            enabled: !isEditing,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: s.workerName,
              helperText: isEditing ? s.workerNameReadOnlyHelp : s.workerNameHelp,
              helperMaxLines: 2,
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
          if (vm.domainMode == DomainMode.custom) ...[
            const SizedBox(height: 12),
            if (zones.isNotEmpty) ...[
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
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CustomDomainGuidePage(s: s),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.tip,
                        size: 15,
                        color: isDark ? MistPalette.warnDark : MistPalette.warnLight,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.customDomainGuideLink,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Icon(
                        AppIcons.disclosure,
                        size: 16,
                        color: cs.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ] else
              Material(
                color: cs.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.7),
                    width: 0.75,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CustomDomainGuidePage(s: s),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.tip,
                          size: 18,
                          color: isDark ? MistPalette.warnDark : MistPalette.warnLight,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.noZonesTitle,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.noZonesSub,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          AppIcons.disclosure,
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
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
                    AppIcons.lock,
                    size: 15,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.tlsDiffHint,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.proxyFallbackTitle),
            subtitle: Text(s.proxyFallbackSub),
            value: vm.enableProxyFallback,
            onChanged: vm.setEnableProxyFallback,
          ),
          if (vm.enableProxyFallback) ...[
            const SizedBox(height: 6),
            _CapsuleSwitch(
              index: vm.useCustomProxyIp ? 1 : 0,
              labels: [s.proxyBuiltInMode, s.proxyCustomMode],
              onChanged: (i) => vm.setUseCustomProxyIp(i == 1),
            ),
            const SizedBox(height: 10),
            if (!vm.useCustomProxyIp)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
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
                    Icon(
                      AppIcons.verified,
                      size: 16,
                      color: isDark ? MistPalette.okDark : MistPalette.okLight,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.proxyBuiltInHint,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              TextField(
                controller: _proxyIpCtrl,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: s.proxyIpLabel,
                  hintText: s.proxyIpHint,
                  helperText: s.proxyCustomHelper,
                  helperMaxLines: 2,
                ),
                onChanged: (v) => vm.proxyIp = v.trim(),
              ),
          ],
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
                    vm.scriptName = _scriptCtrl.text.trim();
                    vm.userUuid = _uuidCtrl.text.trim();
                    vm.subdomainPrefix = _prefixCtrl.text.trim();
                    vm.proxyIp = _proxyIpCtrl.text.trim();
                    final ok = await vm.deploy();
                    if (ok && context.mounted) {
                      vm.setTab(0);
                      _toast(
                        context,
                        isEditing
                            ? s.t('已更新节点：${vm.activeHost}', 'Updated: ${vm.activeHost}')
                            : s.t('部署成功！节点：${vm.activeHost}', 'Deployed: ${vm.activeHost}'),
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
            label: Text(
              vm.isDeploying
                  ? s.deploying
                  : (isEditing ? s.updateWorkerNow : s.deployNow),
            ),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
      ),
    );
  }
}

class _AccountQuotaCard extends StatelessWidget {
  const _AccountQuotaCard({
    required this.account,
    required this.quota,
    required this.loading,
    required this.selected,
    required this.fullWidth,
    required this.s,
    required this.onTap,
    required this.onTapPermissionHint,
  });

  final SavedCfAccount account;
  final AccountQuotaSnapshot? quota;
  final bool loading;
  final bool selected;
  final bool fullWidth;
  final dynamic s;
  final VoidCallback onTap;
  final VoidCallback onTapPermissionHint;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shortName = account.accountName.replaceAll("'s Account", '');
    final hasData = quota != null && quota!.ok;
    final permMissing = quota != null && quota!.permissionMissing;
    final usedRatio = hasData ? quota!.usedRatio : 0.0;
    final remainingRatio = hasData ? quota!.remainingRatio : 0.0;
    final ringColor = quotaStatusColor(
      context,
      usedRatio: usedRatio,
      available: hasData,
    );

    final bg = selected
        ? (isDark ? const Color(0xFF262B34) : const Color(0xFFF6F8FA))
        : (isDark ? const Color(0xFF1F232A) : const Color(0xFFF9FAFB));
    final borderColor = selected
        ? cs.primary.withValues(alpha: isDark ? 0.65 : 0.55)
        : (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE7E9EE));

    final cardContent = Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: selected ? 1.2 : 0.7),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              QuotaRingGauge(
                remainingRatio: remainingRatio,
                color: ringColor,
                size: 46,
                strokeWidth: 4.2,
                loading: loading && quota == null,
                available: hasData,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            shortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? cs.primary.withValues(alpha: 0.14)
                                : cs.onSurface.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${account.workers.length}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              color: selected ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (hasData) ...[
                      Text(
                        s.t(
                          '已用 ${formatCompactCount(quota!.totalRequestsToday)} / ${formatCompactCount(quota!.dailyLimit)}',
                          'Used ${formatCompactCount(quota!.totalRequestsToday)} / ${formatCompactCount(quota!.dailyLimit)}',
                        ) as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                          color: usedRatio >= 0.85
                              ? cs.error
                              : cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Builder(
                        builder: (_) {
                          final d = quota!.timeUntilReset();
                          return Text(
                            s.t(
                              '距每日 08:00 重置还有 ${d.inHours} 小时 ${d.inMinutes % 60} 分',
                              'Resets in ${d.inHours}h ${d.inMinutes % 60}m (UTC 00:00)',
                            ) as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.82),
                            ),
                          );
                        },
                      ),
                    ] else if (permMissing) ...[
                      GestureDetector(
                        onTap: onTapPermissionHint,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                s.t(
                                  '补充「账户分析:读取」看额度',
                                  'Add Analytics:Read for quota',
                                ) as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              AppIcons.disclosure,
                              size: 13,
                              color: cs.primary,
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Text(
                        loading
                            ? (s.t('正在读取今日额度...', 'Loading daily quota...') as String)
                            : (s.t('今日免费额度 100k/天', 'Free tier 100k/day') as String),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (fullWidth) return cardContent;
    return SizedBox(width: 248, child: cardContent);
  }
}

class _WorkerRowCard extends StatelessWidget {
  const _WorkerRowCard({
    required this.item,
    required this.isActive,
    required this.displayHost,
    required this.displayUseTls,
    this.metrics,
    required this.isDeleting,
    required this.okColor,
    required this.s,
    required this.onInspect,
    required this.onUse,
    required this.onEdit,
    required this.onDelete,
  });

  final CfWorkerItem item;
  final bool isActive;
  final String displayHost;
  final bool displayUseTls;
  final WorkerDailyMetrics? metrics;
  final bool isDeleting;
  final Color okColor;
  final dynamic s;
  final VoidCallback onInspect;
  final VoidCallback onUse;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF23262C) : const Color(0xFFF4F4F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? okColor.withValues(alpha: 0.5)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFECEDF0)),
          width: isActive ? 1.0 : 0.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? okColor : cs.outline,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.scriptName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    if (isActive)
                      _MiniTag(text: s.workerInUse as String, color: okColor),
                    _MiniTag(
                      text: displayUseTls ? '443 TLS' : '80 HTTP',
                      color: cs.secondary,
                    ),
                    _MiniTag(
                      text: (item.hasProxyFallback
                          ? s.proxyOnBadge
                          : s.proxyOffBadge) as String,
                      color: item.hasProxyFallback ? okColor : cs.onSurfaceVariant,
                    ),
                    if (metrics != null)
                      _MiniTag(
                        text: s.t(
                          '今日 ${formatCompactCount(metrics!.requests)}',
                          'Today ${formatCompactCount(metrics!.requests)}',
                        ) as String,
                        color: cs.primary,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(width: 17),
              Expanded(
                child: Text(
                  displayHost.isNotEmpty ? displayHost : item.uuid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              if (!isActive && item.preferredHost.isNotEmpty)
                TextButton(
                  onPressed: onUse,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    s.useThisWorker as String,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              IconButton(
                tooltip: s.t('查看节点详细数据', 'Node Traffic Stats') as String,
                icon: Icon(AppIcons.chart, size: 17, color: cs.onSurface),
                visualDensity: VisualDensity.compact,
                onPressed: onInspect,
              ),
              IconButton(
                tooltip: s.editWorkerTip as String,
                icon: Icon(AppIcons.edit, size: 17, color: cs.onSurface),
                visualDensity: VisualDensity.compact,
                onPressed: isDeleting ? null : onEdit,
              ),
              IconButton(
                tooltip: s.deleteWorkerTip as String,
                icon: isDeleting
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(AppIcons.delete, size: 17, color: cs.error),
                visualDensity: VisualDensity.compact,
                onPressed: isDeleting ? null : onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: index == i ? cs.primary : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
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
