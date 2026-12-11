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

/// Kalender tilawah — bisa ditampilkan dalam Masehi atau Hijriah.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime? _anchor; // Masehi: tgl 1 bulan · Hijriah: tgl Masehi awal bulan Hijriah
  bool? _hijriShown;

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _resetAnchor(bool hijri, int adj) {
    final t = _today();
    _anchor = hijri ? HijriDate.monthStart(t, adjustDays: adj) : DateTime(t.year, t.month);
    _hijriShown = hijri;
  }

  void _move(int dir, bool hijri, int adj) {
    setState(() {
      final a = _anchor!;
      if (hijri) {
        _anchor = dir > 0
            ? HijriDate.nextMonthStart(a, adjustDays: adj)
            : HijriDate.prevMonthStart(a, adjustDays: adj);
      } else {
        _anchor = DateTime(a.year, a.month + dir);
      }
    });
  }

  void _showDay(BuildContext context, AppState s, DateTime d) {
    final key = dateKey(d);
    final stat = s.result.days[key];
    final logs = s.activeLogs.where((l) => l.date == key).toList();
    final target = TargetCalc.targetOn(s.targets, key);
    final daily = TargetCalc.daily(target, s.result, key, s.today);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        builder: (c, sc) => ListView(controller: sc, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(d),
              style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(HijriDate.fromDate(d, adjustDays: s.settings.hijriAdjust).toString(),
              style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          if (stat == null)
            const Text('Tidak ada catatan bacaan pada hari ini.')
          else ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              _chip(c, Icons.auto_stories_rounded, '${fmtNum(stat.juz, digits: 2)} juz'),
              _chip(c, Icons.description_outlined,
                  '${fmtNum(stat.pages)} hlm${stat.pagesEstimated ? '*' : ''}'),
              _chip(c, Icons.schedule_rounded, '${stat.minutes} menit'),
              _chip(c, Icons.repeat_rounded, '${stat.sessions} sesi'),
            ]),
            const SizedBox(height: 10),
            if (daily != null)
              Text(daily.achieved
                  ? '✓ Target tercapai (${fmtNum(daily.amount, digits: 2)} ${daily.unit}).'
                  : 'Target hari itu ${fmtNum(daily.amount, digits: 2)} ${daily.unit}; tercatat ${fmtNum(daily.done, digits: 2)}.'),
            for (final k in stat.khatamFinished)
              Text('🌟 Khatam ke-$k selesai pada hari ini.',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 12),
          for (final l in logs)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: LogTile(log: l)),
          if (!d.isAfter(DateTime.now()))
            OutlinedButton.icon(
              icon: const Icon(Icons.add_rounded),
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

  Widget _chip(BuildContext c, IconData i, String t) => Chip(
        avatar: Icon(i, size: 16),
        label: Text(t),
        visualDensity: VisualDensity.compact,
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final th = Theme.of(context);
    final adj = s.settings.hijriAdjust;
    final hijri = s.settings.calendarHijri;
    if (_anchor == null || _hijriShown != hijri) _resetAnchor(hijri, adj);
    final a = _anchor!;

    final List<DateTime> days;
    final String title, subtitle;
    if (hijri) {
      days = HijriDate.monthDays(a, adjustDays: adj);
      title = HijriDate.fromDate(a, adjustDays: adj).monthYear;
      subtitle =
          '${DateFormat('d MMM', 'id_ID').format(days.first)} – ${DateFormat('d MMM y', 'id_ID').format(days.last)}';
    } else {
      final n = DateTime(a.year, a.month + 1, 0).day;
      days = [for (var d = 1; d <= n; d++) DateTime(a.year, a.month, d)];
      title = DateFormat('MMMM y', 'id_ID').format(a);
      final h1 = HijriDate.fromDate(days.first, adjustDays: adj);
      final h2 = HijriDate.fromDate(days.last, adjustDays: adj);
      subtitle = h1.month == h2.month ? h1.monthYear : '${HijriDate.months[h1.month - 1]} – ${h2.monthYear}';
    }
    final lead = days.first.weekday - 1;
    final now = DateTime.now();
    double monthJuz = 0;
    var activeDays = 0, achieved = 0;
    for (final d in days) {
      final st = s.result.days[dateKey(d)];
      if (st != null) {
        monthJuz += st.juz;
        activeDays++;
      }
      if (!d.isAfter(now) &&
          TargetCalc.outcome(s.targets, s.result, dateKey(d), s.today) == DayOutcome.achieved) {
        achieved++;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender tilawah'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: const [
                ButtonSegment(value: false, label: Text('Masehi')),
                ButtonSegment(value: true, label: Text('Hijriah')),
              ],
              selected: {hijri},
              onSelectionChanged: (v) {
                s.settings.calendarHijri = v.first;
                s.saveSettings();
              },
            ),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Column(children: [
              Row(children: [
                IconButton.filledTonal(
                    onPressed: () => _move(-1, hijri, adj),
                    icon: const Icon(Icons.chevron_left_rounded)),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _resetAnchor(hijri, adj)),
                    child: Column(children: [
                      Text(title,
                          style: th.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text(subtitle, style: th.textTheme.labelSmall?.copyWith(color: AppColors.gold)),
                    ]),
                  ),
                ),
                IconButton.filledTonal(
                    onPressed: () => _move(1, hijri, adj),
                    icon: const Icon(Icons.chevron_right_rounded)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                for (final l in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
                  Expanded(
                      child: Center(
                          child: Text(l,
                              style: th.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: l == 'Jum' ? th.colorScheme.primary : null)))),
              ]),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.74,
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                  for (final date in days) _dayCell(context, s, date, hijri, adj, now),
                ],
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 6, children: [
          _legend(th.colorScheme.primary, 'Target tercapai'),
          _legend(th.colorScheme.primary.withValues(alpha: 0.35), 'Ada bacaan'),
          _legend(th.colorScheme.onSurface.withValues(alpha: 0.06), 'Belum ada catatan'),
          const Text('🌟 Khatam', style: TextStyle(fontSize: 12)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _summary(context, '${fmtNum(monthJuz, digits: 1)}', 'juz bulan ini')),
          const SizedBox(width: 10),
          Expanded(child: _summary(context, '$activeDays', 'hari membaca')),
          const SizedBox(width: 10),
          Expanded(child: _summary(context, '$achieved', 'target tercapai')),
        ]),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const LogsScreen())),
          icon: const Icon(Icons.history_rounded),
          label: const Text('Riwayat & koreksi bacaan'),
        ),
      ]),
    );
  }

  Widget _dayCell(BuildContext context, AppState s, DateTime date, bool hijri, int adj, DateTime now) {
    final th = Theme.of(context);
    final key = dateKey(date);
    final st = s.result.days[key];
    final future = date.isAfter(now);
    final o = future ? null : TargetCalc.outcome(s.targets, s.result, key, s.today);
    final isToday = key == s.today;
    Color? bg;
    if (o == DayOutcome.achieved) bg = th.colorScheme.primary;
    if (o == DayOutcome.partial) bg = th.colorScheme.primary.withValues(alpha: 0.3);
    final strong = o == DayOutcome.achieved;
    final h = HijriDate.fromDate(date, adjustDays: adj);
    final main = hijri ? h.day : date.day;
    final sub = hijri ? '${date.day}' : '${h.day}';
    return InkWell(
      onTap: () => _showDay(context, s, date),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: bg ?? th.colorScheme.onSurface.withValues(alpha: future ? 0.02 : 0.05),
          borderRadius: BorderRadius.circular(14),
          border: isToday ? Border.all(color: AppColors.gold, width: 2) : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$main',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: strong ? Colors.white : (future ? th.hintColor : null))),
          Text(sub,
              style: TextStyle(
                  fontSize: 9,
                  color: strong ? Colors.white70 : AppColors.gold.withValues(alpha: 0.9))),
          if (st != null && st.khatamFinished.isNotEmpty)
            const Text('🌟', style: TextStyle(fontSize: 9))
          else if (st != null)
            Text('${fmtNum(st.juz)}j',
                style: TextStyle(fontSize: 9, color: strong ? Colors.white : th.colorScheme.primary)),
        ]),
      ),
    );
  }

  Widget _summary(BuildContext context, String v, String l) {
    final th = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(children: [
          Text(v,
              style: th.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, color: th.colorScheme.primary)),
          Text(l, textAlign: TextAlign.center, style: th.textTheme.labelSmall),
        ]),
      ),
    );
  }

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontSize: 12)),
      ]);
}
