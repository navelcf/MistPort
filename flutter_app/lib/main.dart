import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'ui/home_page.dart';
import 'ui/theme/mist_theme.dart';
import 'ui/view_model.dart';

void main() {
  runApp(const MistPortApp());
}

class MistPortApp extends StatefulWidget {
  const MistPortApp({super.key});

  @override
  State<MistPortApp> createState() => _MistPortAppState();
}

class _MistPortAppState extends State<MistPortApp> {
  final AppViewModel _vm = AppViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          themeMode: _vm.themeMode,
          theme: MistTheme.light(_vm.preset),
          darkTheme: MistTheme.dark(_vm.preset),
          home: HomePage(vm: _vm),
        );
      },
    );
  }
}
