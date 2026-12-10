import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/quran_meta.dart';
import 'log_form_screen.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final logs = s.activeLogs;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat bacaan')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const LogFormScreen())),
        child: const Icon(Icons.add),
      ),
      body: logs.isEmpty
          ? const Center(child: Text('Belum ada catatan bacaan.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) => LogTile(log: logs[i]),
            ),
    );
  }
}

class LogTile extends StatelessWidget {
  const LogTile({super.key, required this.log});
  final ReadingLog log;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final juz = QuranMeta.juzEquivalent(
        log.surahStart, log.ayahStart, log.surahEnd, log.ayahEnd);
    final newAyat = s.result.newAyatPerLog[log.id] ?? 0;
    return Card(
      child: ListTile(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => LogFormScreen(existing: log))),
        title: Text(
            '${QuranMeta.surahNames[log.surahStart - 1]} ${log.ayahStart} → ${QuranMeta.surahNames[log.surahEnd - 1]} ${log.ayahEnd}'),
        subtitle: Text(
          '${DateFormat('EEE, d MMM y', 'id_ID').format(parseDateKey(log.date))} · ${log.time}'
          '\n${fmtNum(juz, digits: 2)} juz'
          '${log.pages != null ? ' · ${fmtNum(log.pages!)} hlm' : ''}'
          '${log.minutes != null ? ' · ${log.minutes} mnt' : ''}'
          ' · $newAyat ayat baru untuk khatam'
          '${log.source == 'app' ? ' · dari mushaf' : ''}',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.edit_outlined, size: 18),
      ),
    );
  }
}
