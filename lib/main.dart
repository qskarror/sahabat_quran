import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/mushaf_data.dart';
import 'data/quran_source.dart';
import 'ui/audio_controller.dart';
import 'ui/home_shell.dart';
import 'ui/screens/page_reader_screen.dart';
import 'ui/widgets/mini_player.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  // Murottal tetap berbunyi di latar belakang + kontrol di notifikasi.
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'id.sahabatkhatam.murottal',
      androidNotificationChannelName: 'Murottal',
      androidNotificationOngoing: true,
    );
  } catch (e) {
    debugPrint('Audio latar belakang tidak tersedia: $e');
  }
  final state = await AppState.create();
  final audio = AyahAudioController(Reciter.byId(state.settings.reciter))
    ..stopAtSurahEnd = state.settings.stopAtSurahEnd;
  MushafData.load(); // siapkan data mushaf di latar belakang
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider.value(value: audio),
    ],
    child: const SahabatKhatamApp(),
  ));
}

class SahabatKhatamApp extends StatelessWidget {
  const SahabatKhatamApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.select<AppState, bool?>((s) => s.settings.darkMode);
    return MaterialApp(
      title: 'Sahabat Khatam',
      navigatorKey: navigatorKey,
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
      // Pemutar mini global di bawah semua layar.
      builder: (context, child) {
        final active = context.select<AyahAudioController, bool>(
            (a) => a.active || a.error != null);
        return Column(children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: active,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          MiniPlayer(onOpen: (s, a) async {
            final m = await MushafData.load();
            navigatorKey.currentState?.push(MaterialPageRoute(
                builder: (_) => PageReaderScreen(initialPage: m.pageOf(s, a))));
          }),
        ]);
      },
      home: const HomeShell(),
    );
  }
}
