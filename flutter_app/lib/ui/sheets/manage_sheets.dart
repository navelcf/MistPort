import 'package:material_ui/material_ui.dart';

import '../view_model.dart';

/// 手动添加自定义优选 IP / 域名弹窗。
Future<void> showAddPreferNodeDialog(
  BuildContext context, {
  required AppViewModel vm,
}) async {
  final addrCtrl = TextEditingController();
  final portCtrl = TextEditingController(text: vm.activeUseTls ? '443' : '80');
  final remarkCtrl = TextEditingController();

  final s = vm.s;
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        constraints: const BoxConstraints(minWidth: 300, maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.addNodeTitle,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                s.addNodeSub,
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: addrCtrl,
                autofocus: true,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: s.addrLabel,
                  hintText: '104.18.38.97 / custom.domain.com',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: portCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.portLabel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: remarkCtrl,
                      decoration: InputDecoration(
                        labelText: s.remarkLabel,
                        hintText: s.t('例如 自选-香港', 'e.g. Custom-HK'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(s.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final addr = addrCtrl.text.trim();
                      if (addr.isEmpty) return;
                      final port = int.tryParse(portCtrl.text.trim());
                      vm.addPreferNode(
                        address: addr,
                        port: port,
                        remark: remarkCtrl.text.trim(),
                      );
                      Navigator.of(ctx).pop();
                    },
                    child: Text(s.confirmAdd),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  addrCtrl.dispose();
  portCtrl.dispose();
  remarkCtrl.dispose();
}
