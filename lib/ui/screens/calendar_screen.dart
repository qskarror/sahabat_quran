import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/hijri.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/target_calc.dart';
import 'log_form_screen.dart';
import 'logs_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _showDay(BuildContext context, AppState s, DateTime d) {
    final key = dateKey(d);
    final stat = s.result.days[key];
    final logs = s.activeLogs.where((l) => l.date == key).toList();
    final target = TargetCalc.targetOn(s.targets, key);
    final daily = TargetCalc.daily(target, s.result, key, s.today);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        builder: (c, sc) => ListView(controller: sc, padding: const EdgeInsets.all(16), children: [
          Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(d),
              style: Theme.of(c).textTheme.titleMedium),
          Text(HijriDate.fromDate(d, adjustDays: s.settings.hijriAdjust).toString(),
              style: const TextStyle(color: AppColors.gold)),
          const SizedBox(height: 12),
          if (stat == null)
            const Text('Tidak ada catatan bacaan pada hari ini.')
          else ...[
            Text('${fmtNum(stat.juz, digits: 2)} juz · '
                '${fmtNum(stat.pages)} halaman${stat.pagesEstimated ? ' (sebagian perkiraan)' : ''} · '
                '${stat.minutes} menit · ${stat.sessions} sesi'),
            if (daily != null)
              Text(daily.achieved
                  ? 'Target tercapai (${fmtNum(daily.amount, digits: 2)} ${daily.unit}).'
                  : 'Target hari itu ${fmtNum(daily.amount, digits: 2)} ${daily.unit}; tercatat ${fmtNum(daily.done, digits: 2)}.'),
            for (final k in stat.khatamFinished)
              Text('🌟 Khatam ke-$k selesai pada hari ini.',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 12),
          for (final l in logs)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: LogTile(log: l)),
          if (!d.isAfter(DateTime.now()))
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Tambah catatan untuk tanggal ini'),
              onPressed: () {
                Navigator.pop(c);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => LogFormScreen(initialDate: d)));
              },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final th = Theme.of(context);
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final now = DateTime.now();

    double monthJuz = 0;
    int activeDays = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final st = s.result.days[dateKey(DateTime(_month.year, _month.month, d))];
      if (st != null) {
        monthJuz += st.juz;
        activeDays++;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender tilawah')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Row(children: [
          IconButton(
              onPressed: () =>
                  setState(() => _month = DateTime(_month.year, _month.month - 1)),
              icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Text(DateFormat('MMMM y', 'id_ID').format(_month),
                textAlign: TextAlign.center, style: th.textTheme.titleMedium),
          ),
          IconButton(
              onPressed: () =>
                  setState(() => _month = DateTime(_month.year, _month.month + 1)),
              icon: const Icon(Icons.chevron_right)),
        ]),
        Row(children: [
          for (final l in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
            Expanded(child: Center(child: Text(l, style: th.textTheme.labelSmall))),
        ]),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.78,
          children: [
            for (var i = 0; i < lead; i++) const SizedBox.shrink(),
            for (var d = 1; d <= daysInMonth; d++)
              Builder(builder: (context) {
                final date = DateTime(_month.year, _month.month, d);
                final key = dateKey(date);
                final st = s.result.days[key];
                final future = date.isAfter(now);
                final o = future
                    ? null
                    : TargetCalc.outcome(s.targets, s.result, key, s.today);
                final isToday = key == s.today;
                Color? bg;
                if (o == DayOutcome.achieved) bg = th.colorScheme.primary;
                if (o == DayOutcome.partial) {
                  bg = th.colorScheme.primary.withValues(alpha: 0.35);
                }
                final onBg = o == DayOutcome.achieved ? Colors.white : null;
                return InkWell(
                  onTap: () => _showDay(context, s, date),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: bg ?? th.colorScheme.onSurface.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(10),
                      border: isToday ? Border.all(color: AppColors.gold, width: 2) : null,
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('$d',
                          style: TextStyle(fontWeight: FontWeight.w600, color: onBg)),
                      if (st != null)
                        Text('${fmtNum(st.juz)} jz',
                            style: TextStyle(fontSize: 9, color: onBg)),
                      if (st != null && st.khatamFinished.isNotEmpty)
                        const Text('🌟', style: TextStyle(fontSize: 10)),
                    ]),
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 14, runSpacing: 6, children: [
          _legend(th.colorScheme.primary, 'Target tercapai'),
          _legend(th.colorScheme.primary.withValues(alpha: 0.35), 'Ada bacaan'),
          _legend(th.colorScheme.onSurface.withValues(alpha: 0.06), 'Belum ada catatan'),
          const Text('🌟 Khatam'),
        ]),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            title: Text('Bulan ini: ${fmtNum(monthJuz, digits: 2)} juz'),
            subtitle: Text('$activeDays hari membaca'),
            trailing: TextButton(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const LogsScreen())),
              child: const Text('Riwayat'),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 14,
            height: 14,
            decoration:
                BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontSize: 12)),
      ]);
}
