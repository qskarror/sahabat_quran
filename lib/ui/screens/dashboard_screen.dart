import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/hijri.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/target_calc.dart';
import '../widgets/common.dart';
import 'doa_screen.dart';
import 'khatam_screen.dart';
import 'log_form_screen.dart';
import 'page_reader_screen.dart';
import 'target_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenMushaf});
  final VoidCallback onOpenMushaf;

  String _salam() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final th = Theme.of(context);
    final now = DateTime.now();
    final hijri = HijriDate.fromDate(now, adjustDays: s.settings.hijriAdjust);
    final masehi = DateFormat('EEEE, d MMMM y', 'id_ID').format(now);
    final r = s.result;
    final target = s.activeTarget;
    final daily = s.todayTarget;
    final cyc = r.current;
    final reminder = s.nextReminder;
    final lastPage = s.settings.lastPage;
    void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
          // ---------- Hero ----------
          OrnamentHeader(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("Assalamu'alaikum · ${_salam()}",
                        style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(s.greetingName,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20)),
                      child: Text(hijri.toString(),
                          style: const TextStyle(
                              color: AppColors.gold, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                    const SizedBox(height: 4),
                    Text(masehi, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ]),
                ),
                _TargetRing(target: target, daily: daily, onTap: () => go(const TargetScreen())),
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold, foregroundColor: AppColors.emeraldDeep),
                    onPressed: () => lastPage != null
                        ? go(PageReaderScreen(initialPage: lastPage))
                        : onOpenMushaf(),
                    icon: const Icon(Icons.auto_stories_rounded),
                    label: Text(lastPage != null ? 'Lanjut hal. $lastPage' : 'Mulai membaca'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38)),
                    onPressed: () => go(const LogFormScreen()),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Catat bacaan'),
                  ),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          // ---------- Aksi cepat ----------
          Row(children: [
            _Quick(icon: Icons.menu_book_rounded, label: 'Mushaf', onTap: onOpenMushaf),
            _Quick(icon: Icons.flag_rounded, label: 'Target', onTap: () => go(const TargetScreen())),
            _Quick(
                icon: Icons.workspace_premium_rounded,
                label: 'Khatam',
                onTap: () => go(const KhatamScreen())),
            _Quick(
                icon: Icons.volunteer_activism_rounded,
                label: 'Doa',
                onTap: () => go(const DoaScreen())),
          ]),
          // ---------- Khatam ----------
          const SectionTitle('Perjalanan khatam'),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => go(const KhatamScreen()),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('Khatam ke-${cyc.number}',
                        style: th.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${(cyc.percent * 100).toStringAsFixed(1).replaceAll('.', ',')}%',
                        style: th.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800, color: th.colorScheme.primary)),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: cyc.percent,
                      minHeight: 12,
                      color: th.colorScheme.primary,
                      backgroundColor: th.colorScheme.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('${fmtNum(cyc.coveredJuz)} dari 30 juz · ${r.completedCount} khatam selesai',
                      style: th.textTheme.bodySmall),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TileGrid(children: [
            StatTile(
                icon: Icons.auto_stories_rounded,
                label: 'Total juz dibaca',
                value: fmtNum(r.totalJuzRead),
                hint: 'termasuk mengulang'),
            StatTile(
                icon: Icons.schedule_rounded,
                label: 'Waktu membaca',
                value: '${r.totalMinutes ~/ 60}j ${r.totalMinutes % 60}m'),
            StatTile(
                icon: Icons.workspace_premium_rounded,
                label: 'Khatam selesai',
                value: '${r.completedCount}'),
          ]),
          // ---------- Aktivitas ----------
          const SectionTitle('Aktivitas 5 minggu terakhir'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: _MiniHeatmap(state: s),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: CircleAvatar(
                backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                child: const Icon(Icons.notifications_active_rounded, color: AppColors.gold),
              ),
              title: Text(reminder == null
                  ? 'Belum ada pengingat aktif'
                  : '${reminder.label} · ${reminder.hour.toString().padLeft(2, '0')}:${reminder.minute.toString().padLeft(2, '0')}'),
              subtitle: reminder == null ? null : Text(reminder.message),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '“Tidak harus banyak, yang terpenting terus membaca, menjaga istiqamah, memahami, dan mengamalkan Al-Qur\'an.”',
            textAlign: TextAlign.center,
            style: th.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
          ),
        ]),
      ),
    );
  }
}

class _TargetRing extends StatelessWidget {
  const _TargetRing({required this.target, required this.daily, required this.onTap});
  final ReadingTarget? target;
  final DailyTarget? daily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paused = target?.status == 'paused';
    final d = daily;
    final ratio = d?.ratio ?? 0;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 96,
        height: 96,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: 96,
            height: 96,
            child: CircularProgressIndicator(
              value: ratio.toDouble(),
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              color: AppColors.gold,
              backgroundColor: Colors.white24,
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            if (target == null || paused)
              Icon(paused ? Icons.pause_rounded : Icons.flag_outlined, color: Colors.white)
            else ...[
              Text('${fmtNum(d!.done, digits: 1)}/${fmtNum(d.amount, digits: 1)}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              Text('${d.unit} hari ini',
                  style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ],
            if (paused)
              const Text('dijeda', style: TextStyle(color: Colors.white70, fontSize: 10)),
            if (target == null)
              const Text('buat target', style: TextStyle(color: Colors.white70, fontSize: 10)),
          ]),
        ]),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: th.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: th.colorScheme.primary),
            ),
            const SizedBox(height: 6),
            Text(label, style: th.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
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
    final monday = todayDate
        .subtract(Duration(days: todayDate.weekday - 1))
        .subtract(const Duration(days: 28));
    final cells = <Widget>[];
    for (var i = 0; i < 35; i++) {
      final d = DateTime(monday.year, monday.month, monday.day + i);
      final key = dateKey(d);
      final future = d.isAfter(now);
      final o = future ? null : TargetCalc.outcome(state.targets, state.result, key, state.today);
      Color c;
      switch (o) {
        case DayOutcome.achieved:
          c = t.colorScheme.primary;
        case DayOutcome.partial:
          c = t.colorScheme.primary.withValues(alpha: 0.4);
        case DayOutcome.paused:
          c = t.colorScheme.secondary.withValues(alpha: 0.4);
        default:
          c = t.colorScheme.onSurface.withValues(alpha: future ? 0.03 : 0.07);
      }
      cells.add(Tooltip(
        message: key,
        child: Container(
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(7),
            border: key == state.today ? Border.all(color: AppColors.gold, width: 2) : null,
          ),
        ),
      ));
    }
    return Column(children: [
      Row(children: [
        for (final l in ['Sn', 'Sl', 'Rb', 'Km', 'Jm', 'Sb', 'Mg'])
          Expanded(child: Center(child: Text(l, style: t.textTheme.labelSmall))),
      ]),
      const SizedBox(height: 4),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.5,
        children: cells,
      ),
    ]);
  }
}
