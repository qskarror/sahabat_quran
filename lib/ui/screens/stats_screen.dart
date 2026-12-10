import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/target_calc.dart';
import '../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final r = s.result;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 30 hari terakhir
    final last30 = List.generate(30, (i) => today.subtract(Duration(days: 29 - i)));
    final juz30 = last30.map((d) => r.days[dateKey(d)]?.juz ?? 0).toList();
    final activeDays30 = juz30.where((v) => v > 0).length;
    final avgDaily = juz30.fold(0.0, (a, b) => a + b) / 30;

    // 12 minggu terakhir
    final weekly = <double>[];
    final weekLabels = <String>[];
    final monday = today.subtract(Duration(days: today.weekday - 1));
    for (var w = 11; w >= 0; w--) {
      final start = monday.subtract(Duration(days: 7 * w));
      var sum = 0.0;
      for (var i = 0; i < 7; i++) {
        sum += r.days[dateKey(start.add(Duration(days: i)))]?.juz ?? 0;
      }
      weekly.add(sum);
      weekLabels.add(DateFormat('d/M').format(start));
    }
    final avgWeekly = weekly.fold(0.0, (a, b) => a + b) / weekly.length;

    // 12 bulan terakhir
    final monthly = <double>[];
    final monthLabels = <String>[];
    final khatamPerMonth = <int>[];
    for (var m = 11; m >= 0; m--) {
      final mDate = DateTime(today.year, today.month - m);
      final prefix = DateFormat('yyyy-MM').format(mDate);
      var sum = 0.0;
      var kh = 0;
      for (final e in r.days.entries) {
        if (e.key.startsWith(prefix)) {
          sum += e.value.juz;
          kh += e.value.khatamFinished.length;
        }
      }
      monthly.add(sum);
      khatamPerMonth.add(kh);
      monthLabels.add(DateFormat('MMM\nyy', 'id_ID').format(mDate));
    }

    // Khatam per tahun
    final perYear = <String, int>{};
    for (final c in r.completed) {
      final y = c.endDate!.substring(0, 4);
      perYear[y] = (perYear[y] ?? 0) + 1;
    }

    // Target vs realisasi 14 hari
    final last14 = last30.sublist(16);
    final real14 = <double>[];
    final tgt14 = <double>[];
    for (final d in last14) {
      final k = dateKey(d);
      final t = TargetCalc.targetOn(s.targets, k);
      final dt = TargetCalc.daily(t, r, k, s.today);
      real14.add(dt?.done ?? 0);
      tgt14.add(dt?.amount ?? 0);
    }
    final unit14 = TargetCalc.daily(
                TargetCalc.targetOn(s.targets, s.today), r, s.today, s.today)
            ?.unit ??
        'juz';
    final hours = r.totalMinutes ~/ 60, mins = r.totalMinutes % 60;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TileGrid(children: [
          StatTile(label: 'Total juz dibaca', value: fmtNum(r.totalJuzRead), icon: Icons.auto_stories),
          StatTile(label: 'Total halaman', value: fmtNum(r.totalPages, digits: 0), icon: Icons.description_outlined, hint: 'sebagian bisa perkiraan'),
          StatTile(label: 'Total waktu', value: '${hours}j ${mins}m', icon: Icons.schedule),
          StatTile(label: 'Jumlah khatam', value: '${r.completedCount}', icon: Icons.workspace_premium),
          StatTile(label: 'Rata-rata harian', value: '${fmtNum(avgDaily, digits: 2)} juz', icon: Icons.today, hint: '30 hari terakhir'),
          StatTile(label: 'Rata-rata mingguan', value: '${fmtNum(avgWeekly, digits: 2)} juz', icon: Icons.date_range, hint: '12 minggu terakhir'),
          StatTile(label: 'Konsistensi', value: '${(activeDays30 / 30 * 100).round()}%', icon: Icons.favorite_outline, hint: '$activeDays30 dari 30 hari'),
        ]),
        const SectionTitle('Juz per hari · 30 hari terakhir'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SimpleBarChart(
              values: juz30,
              unit: 'juz',
              labels: [for (final d in last30) d.day % 5 == 0 || d == today ? '${d.day}' : ''],
            ),
          ),
        ),
        SectionTitle('Target vs realisasi · 14 hari ($unit14)'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              SimpleBarChart(
                values: real14,
                compare: tgt14,
                labels: [for (final d in last14) '${d.day}'],
              ),
              const SizedBox(height: 6),
              Text('Batang hijau = realisasi, garis emas = target',
                  style: Theme.of(context).textTheme.labelSmall),
            ]),
          ),
        ),
        const SectionTitle('Juz per minggu'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SimpleBarChart(values: weekly, labels: weekLabels, unit: 'juz'),
          ),
        ),
        const SectionTitle('Perkembangan bulanan'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SimpleBarChart(values: monthly, labels: monthLabels, unit: 'juz'),
          ),
        ),
        const SectionTitle('Khatam per bulan & tahun'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('12 bulan terakhir: ${khatamPerMonth.fold(0, (a, b) => a + b)} khatam'),
              const SizedBox(height: 6),
              if (perYear.isEmpty) const Text('Belum ada khatam yang selesai.'),
              for (final e in perYear.entries.toList()..sort((a, b) => b.key.compareTo(a.key)))
                Text('Tahun ${e.key}: ${e.value} khatam'),
            ]),
          ),
        ),
      ]),
    );
  }
}
