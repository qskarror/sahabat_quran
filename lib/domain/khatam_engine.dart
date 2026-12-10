import 'dart:typed_data';

import '../data/models.dart';
import '../data/quran_meta.dart';

/// Satu putaran khatam: terhitung selesai saat SEMUA 6.236 ayat (30 juz)
/// sudah tercatat dibaca minimal sekali dalam putaran ini.
class KhatamCycle {
  KhatamCycle(this.number, this.startDate);
  final int number;
  String startDate;
  String? endDate;
  final Uint8List covered = Uint8List(QuranMeta.totalAyat);
  int coveredCount = 0;
  double coveredJuz = 0; // setara-juz unik dalam putaran ini

  bool get finished => endDate != null;
  double get percent => coveredCount / QuranMeta.totalAyat;

  /// Juz 1..30 yang sudah lengkap pada putaran ini.
  List<bool> juzComplete() {
    final res = List<bool>.filled(30, true);
    for (var i = 0; i < QuranMeta.totalAyat; i++) {
      if (covered[i] == 0) res[QuranMeta.juzOfIndex(i) - 1] = false;
    }
    return res;
  }

  /// Progres per juz (0..1).
  List<double> juzProgress() {
    final c = List<int>.filled(30, 0);
    for (var i = 0; i < QuranMeta.totalAyat; i++) {
      if (covered[i] == 1) c[QuranMeta.juzOfIndex(i) - 1]++;
    }
    return List.generate(30, (j) => c[j] / QuranMeta.juzSizes[j]);
  }
}

class DayStat {
  DayStat(this.date);
  final String date;
  double juz = 0; // seluruh bacaan (termasuk mengulang) — aktivitas tilawah
  double newJuz = 0; // bacaan baru yang menambah progres khatam
  double pages = 0;
  bool pagesEstimated = false;
  int minutes = 0;
  int sessions = 0;
  final List<String> logIds = [];
  final List<int> khatamFinished = [];
}

class KhatamResult {
  KhatamResult(this.cycles, this.days, this.newAyatPerLog, this.cumulativeUniqueJuz);
  final List<KhatamCycle> cycles;
  final Map<String, DayStat> days;
  final Map<String, int> newAyatPerLog;

  /// Total setara-juz unik (progres khatam kumulatif) setelah setiap tanggal.
  final List<MapEntry<String, double>> cumulativeUniqueJuz;

  KhatamCycle get current => cycles.last;
  int get completedCount => cycles.where((c) => c.finished).length;
  List<KhatamCycle> get completed => cycles.where((c) => c.finished).toList();

  double get totalUniqueJuz =>
      cumulativeUniqueJuz.isEmpty ? 0 : cumulativeUniqueJuz.last.value;

  double get totalJuzRead => days.values.fold(0.0, (a, d) => a + d.juz);
  double get totalPages => days.values.fold(0.0, (a, d) => a + d.pages);
  int get totalMinutes => days.values.fold(0, (a, d) => a + d.minutes);

  /// Progres khatam unik yang tercapai sejak tanggal tertentu (inklusif).
  double uniqueJuzSince(String date) {
    double before = 0;
    for (final e in cumulativeUniqueJuz) {
      if (e.key.compareTo(date) < 0) {
        before = e.value;
      } else {
        break;
      }
    }
    return totalUniqueJuz - before;
  }
}

/// Mesin penghitung khatam.
/// - Memutar ulang seluruh catatan (urut tanggal, jam, waktu dibuat), sehingga
///   koreksi/hapus catatan otomatis memperbaiki hasil.
/// - Ayat yang dibaca berulang dalam putaran yang sama TIDAK menambah progres
///   khatam (dihitung sebagai aktivitas tilawah saja).
class KhatamEngine {
  static KhatamResult compute(List<ReadingLog> logs) {
    final active = logs.where((l) => !l.deleted).toList()
      ..sort((a, b) {
        final c = a.date.compareTo(b.date);
        if (c != 0) return c;
        final t = a.time.compareTo(b.time);
        if (t != 0) return t;
        return a.createdAt.compareTo(b.createdAt);
      });

    final cycles = <KhatamCycle>[
      KhatamCycle(1, active.isEmpty ? dateKey(DateTime.now()) : active.first.date)
    ];
    final days = <String, DayStat>{};
    final newPerLog = <String, int>{};
    final cumulative = <MapEntry<String, double>>[];
    double uniqueTotal = 0;

    for (final log in active) {
      if (!QuranMeta.isValid(log.surahStart, log.ayahStart) ||
          !QuranMeta.isValid(log.surahEnd, log.ayahEnd)) {
        continue;
      }
      final day = days.putIfAbsent(log.date, () => DayStat(log.date));
      var newCount = 0;
      double juzAll = 0;
      double juzNew = 0;
      for (final i in QuranMeta.rangeIndices(
          log.surahStart, log.ayahStart, log.surahEnd, log.ayahEnd)) {
        final w = QuranMeta.juzWeight(i);
        juzAll += w;
        var cyc = cycles.last;
        if (cyc.covered[i] == 0) {
          cyc.covered[i] = 1;
          cyc.coveredCount++;
          cyc.coveredJuz += w;
          newCount++;
          juzNew += w;
          if (cyc.coveredCount == QuranMeta.totalAyat) {
            cyc.endDate = log.date;
            day.khatamFinished.add(cyc.number);
            cycles.add(KhatamCycle(cyc.number + 1, log.date));
          }
        }
      }
      newPerLog[log.id] = newCount;
      uniqueTotal += juzNew;
      day.juz += juzAll;
      day.newJuz += juzNew;
      if (log.pages != null) {
        day.pages += log.pages!;
      } else {
        day.pages += juzAll * QuranMeta.pagesPerJuz;
        day.pagesEstimated = true;
      }
      day.minutes += log.minutes ?? 0;
      day.sessions++;
      day.logIds.add(log.id);

      if (cumulative.isNotEmpty && cumulative.last.key == log.date) {
        cumulative[cumulative.length - 1] = MapEntry(log.date, uniqueTotal);
      } else {
        cumulative.add(MapEntry(log.date, uniqueTotal));
      }
    }
    return KhatamResult(cycles, days, newPerLog, cumulative);
  }
}
