import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/app_state.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final state = await AppState.create();
  runApp(ChangeNotifierProvider.value(value: state, child: const SahabatKhatamApp()));
}

class SahabatKhatamApp extends StatelessWidget {
  const SahabatKhatamApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.select<AppState, bool?>((s) => s.settings.darkMode);
    return MaterialApp(
      title: 'Sahabat Khatam',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: dark == null
          ? ThemeMode.system
          : (dark ? ThemeMode.dark : ThemeMode.light),
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeShell(),
    );
  }
}
