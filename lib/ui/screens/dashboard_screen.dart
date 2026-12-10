import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/hijri.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/quran_meta.dart';
import '../../domain/target_calc.dart';
import '../widgets/common.dart';
import 'khatam_screen.dart';
import 'log_form_screen.dart';
import 'reader_screen.dart';
import 'target_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenMushaf});
  final VoidCallback onOpenMushaf;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final now = DateTime.now();
    final hijri = HijriDate.fromDate(now, adjustDays: s.settings.hijriAdjust);
    final masehi = DateFormat('EEEE, d MMMM y', 'id_ID').format(now);
    final r = s.result;
    final target = s.activeTarget;
    final daily = s.todayTarget;
    final cyc = r.current;
    final last = (s.settings.lastSurah, s.settings.lastAyah);
    final reminder = s.nextReminder;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const LogFormScreen())),
        icon: const Icon(Icons.edit_note),
        label: const Text('Catat bacaan'),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
          OrnamentHeader(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("Assalamu'alaikum,",
                  style: TextStyle(color: Colors.white70, fontSize: 14)),
              Text(s.greetingName,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(hijri.toString(),
                  style: const TextStyle(color: AppColors.gold, fontSize: 15)),
              Text(masehi, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.emeraldDeep),
                    onPressed: onOpenMushaf,
                    icon: const Icon(Icons.menu_book),
                    label: const Text('Baca Al-Qur\'an'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54)),
                    onPressed: last.$1 == null
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ReaderScreen(
                                    surah: last.$1!, initialAyah: last.$2 ?? 1))),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(
                      last.$1 == null
                          ? 'Belum ada'
                          : '${QuranMeta.surahNames[last.$1! - 1]} ${last.$2}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ]),
            ]),
          ),
          const SectionTitle('Target hari ini'),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const TargetScreen())),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _TodayTarget(target: target, daily: daily),
              ),
            ),
          ),
          const SectionTitle('Perjalanan khatam'),
          TileGrid(children: [
            StatTile(
              icon: Icons.auto_stories,
              label: 'Total juz dibaca',
              value: fmtNum(r.totalJuzRead),
              hint: 'termasuk mengulang',
            ),
            StatTile(
              icon: Icons.donut_large,
              label: 'Khatam ke-${cyc.number}',
              value: '${(cyc.percent * 100).toStringAsFixed(1).replaceAll('.', ',')}%',
              hint: '${fmtNum(cyc.coveredJuz)} dari 30 juz',
            ),
            StatTile(
              icon: Icons.workspace_premium,
              label: 'Khatam selesai',
              value: '${r.completedCount}',
              hint: 'kali',
            ),
          ]),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const KhatamScreen())),
              child: const Text('Lihat detail khatam →'),
            ),
          ),
          const SectionTitle('Aktivitas 5 minggu terakhir'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _MiniHeatmap(state: s),
            ),
          ),
          const SectionTitle('Pengingat berikutnya'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: Text(reminder == null
                  ? 'Belum ada pengingat aktif'
                  : '${reminder.label} · ${reminder.hour.toString().padLeft(2, '0')}:${reminder.minute.toString().padLeft(2, '0')}'),
              subtitle: reminder == null ? null : Text(reminder.message),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '“Tidak harus banyak, yang terpenting terus membaca, menjaga istiqamah, memahami, dan mengamalkan Al-Qur\'an.”',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontStyle: FontStyle.italic),
          ),
        ]),
      ),
    );
  }
}

class _TodayTarget extends StatelessWidget {
  const _TodayTarget({required this.target, required this.daily});
  final ReadingTarget? target;
  final DailyTarget? daily;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    if (target == null) {
      return const Text('Belum ada target. Ketuk untuk membuat target sesuai kemampuanmu.');
    }
    if (target!.status == 'paused') {
      return Row(children: [
        const Icon(Icons.pause_circle_outline),
        const SizedBox(width: 10),
        Expanded(
            child: Text('Target sedang dijeda. Bacaan tetap bisa dicatat kapan saja.',
                style: t.textTheme.bodyMedium)),
      ]);
    }
    final d = daily!;
    final unit = d.unit;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(target!.type.label, style: t.textTheme.labelLarge),
      const SizedBox(height: 6),
      Text('${fmtNum(d.done, digits: 2)} / ${fmtNum(d.amount, digits: 2)} $unit',
          style: t.textTheme.headlineSmall?.copyWith(
              color: t.colorScheme.primary, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: d.ratio,
          minHeight: 10,
          backgroundColor: t.colorScheme.primary.withValues(alpha: 0.12),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        d.achieved
            ? 'Alhamdulillah, target hari ini tercapai.'
            : d.done > 0
                ? 'Setiap ayat bernilai. Lanjutkan semampunya.'
                : 'Mulai dari yang ringan saja, satu halaman pun baik.',
        style: t.textTheme.bodySmall,
      ),
    ]);
  }
}

class _MiniHeatmap extends StatelessWidget {
  const _MiniHeatmap({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    // 5 minggu, dimulai Senin 4 minggu lalu
    final monday = todayDate
        .subtract(Duration(days: todayDate.weekday - 1))
        .subtract(const Duration(days: 28));
    final cells = <Widget>[];
    for (var i = 0; i < 35; i++) {
      final d = monday.add(Duration(days: i));
      final key = dateKey(d);
      final future = d.isAfter(now);
      final o = future
          ? null
          : TargetCalc.outcome(state.targets, state.result, key, state.today);
      Color c;
      switch (o) {
        case DayOutcome.achieved:
          c = t.colorScheme.primary;
        case DayOutcome.partial:
          c = t.colorScheme.primary.withValues(alpha: 0.45);
        case DayOutcome.paused:
          c = t.colorScheme.secondary.withValues(alpha: 0.4);
        default:
          c = t.colorScheme.onSurface.withValues(alpha: future ? 0.03 : 0.08);
      }
      cells.add(Tooltip(
        message: key,
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
          height: 22,
        ),
      ));
    }
    return Column(children: [
      Row(children: [
        for (final l in ['Sn', 'Sl', 'Rb', 'Km', 'Jm', 'Sb', 'Mg'])
          Expanded(child: Center(child: Text(l, style: t.textTheme.labelSmall))),
      ]),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.6,
        children: cells,
      ),
    ]);
  }
}
