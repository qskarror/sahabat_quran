import '../data/models.dart';
import 'khatam_engine.dart';

enum DayOutcome { achieved, partial, none, paused, noTarget }

class DailyTarget {
  DailyTarget(this.unit, this.amount, this.done);
  final String unit; // juz | halaman | menit
  final double amount;
  final double done;
  double get ratio => amount <= 0 ? 1 : (done / amount).clamp(0, 1);
  bool get achieved => done + 1e-9 >= amount;
}

class TargetCalc {
  /// Target yang berlaku pada tanggal tertentu (riwayat target tetap dipakai).
  static ReadingTarget? targetOn(List<ReadingTarget> targets, String date) {
    ReadingTarget? best;
    for (final t in targets) {
      if (t.deleted) continue;
      if (t.startDate.compareTo(date) > 0) continue;
      if (t.archivedAt != null && t.archivedAt!.compareTo(date) <= 0) continue;
      if (best == null || t.startDate.compareTo(best.startDate) >= 0) best = t;
    }
    return best;
  }

  static int daysBetween(String a, String b) =>
      parseDateKey(b).difference(parseDateKey(a)).inDays;

  /// Kebutuhan juz per hari untuk target khatam/tanggal.
  /// - Dengan tanggal selesai: sisa juz ÷ sisa hari (termasuk hari ini).
  /// - Tanpa tanggal selesai: memakai `amount` (juz/hari) pilihan pengguna.
  static double juzPerDayFor(ReadingTarget t, KhatamResult r, String today) {
    if (t.endDate == null) return t.amount > 0 ? t.amount : 1;
    final done = r.uniqueJuzSince(t.startDate);
    // Bacaan hari ini jangan mengurangi kebutuhan hari ini.
    final todayNew = r.days[today]?.newJuz ?? 0;
    final remaining = (t.requiredJuz - (done - todayNew)).clamp(0, double.infinity);
    final daysLeft = daysBetween(today, t.endDate!) + 1;
    if (daysLeft <= 0) return remaining.toDouble();
    return remaining / daysLeft;
  }

  static DailyTarget? daily(
      ReadingTarget? t, KhatamResult r, String date, String today) {
    if (t == null) return null;
    final d = r.days[date];
    switch (t.type) {
      case TargetType.juz:
        return DailyTarget('juz', t.amount, d?.juz ?? 0);
      case TargetType.pages:
        return DailyTarget('halaman', t.amount, d?.pages ?? 0);
      case TargetType.minutes:
        return DailyTarget('menit', t.amount, (d?.minutes ?? 0).toDouble());
      case TargetType.khatam:
      case TargetType.date:
        double need;
        if (date == today) {
          need = juzPerDayFor(t, r, today);
        } else if (t.endDate != null) {
          final total = daysBetween(t.startDate, t.endDate!) + 1;
          need = total > 0 ? t.requiredJuz / total : t.requiredJuz.toDouble();
        } else {
          need = t.amount > 0 ? t.amount : 1;
        }
        return DailyTarget('juz', need, d?.juz ?? 0);
    }
  }

  static DayOutcome outcome(List<ReadingTarget> targets, KhatamResult r,
      String date, String today) {
    final t = targetOn(targets, date);
    final d = r.days[date];
    if (t == null) return d == null ? DayOutcome.noTarget : DayOutcome.partial;
    if (t.status == 'paused' && date == today) return DayOutcome.paused;
    final dt = daily(t, r, date, today)!;
    if (dt.achieved && d != null) return DayOutcome.achieved;
    return d == null ? DayOutcome.none : DayOutcome.partial;
  }

  /// Progres target khatam: juz unik sejak target dimulai / total kebutuhan.
  static (double done, int required) khatamProgress(
      ReadingTarget t, KhatamResult r) {
    final done = r.uniqueJuzSince(t.startDate);
    return (done.clamp(0, t.requiredJuz.toDouble()).toDouble(), t.requiredJuz);
  }
}
