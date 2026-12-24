import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'core/app.dart';
import 'core/bank.dart';
import 'core/store.dart';
import 'ui/onboarding.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationSupportDirectory();
  final store = Store(File(p.join(dir.path, 'du_lieu.json')));
  await store.load();
  final bank = Bank(store, Directory(p.join(dir.path, 'goi_de')));
  await bank.load();
  final app = App(store: store, bank: bank);
  runApp(StudyApp(app));
  await app.init();
}

class StudyApp extends StatelessWidget {
  const StudyApp(this.app, {super.key});
  final App app;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00696E), brightness: b),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
    );
    return AppScope(
      app: app,
      child: MaterialApp(
        title: 'Học Tập 13 Ngày',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(builder: (c) => AppScope.of(c).ready ? const Shell() : const Onboarding()),
      ),
    );
  }
}
