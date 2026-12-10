import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_khatam/data/models.dart';
import 'package:sahabat_khatam/data/quran_meta.dart';
import 'package:sahabat_khatam/domain/khatam_engine.dart';
import 'package:sahabat_khatam/domain/target_calc.dart';

ReadingLog log(String date, int s1, int a1, int s2, int a2, {String time = '05:00'}) =>
    ReadingLog(
      id: newId(),
      date: date,
      time: time,
      surahStart: s1,
      ayahStart: a1,
      surahEnd: s2,
      ayahEnd: a2,
      createdAt: nowIso(),
      updatedAt: nowIso(),
    );

ReadingLog juzLog(String date, int juz) {
  final s = QuranMeta.juzStart(juz), e = QuranMeta.juzEnd(juz);
  return log(date, s.$1, s.$2, e.$1, e.$2);
}

String day(int i) => dateKey(DateTime(2026, 1, 1).add(Duration(days: i)));

void main() {
  test('metadata: 114 surah, 6236 ayat, 30 juz', () {
    expect(QuranMeta.ayahCounts.length, 114);
    expect(QuranMeta.ayahCounts.reduce((a, b) => a + b), 6236);
    expect(QuranMeta.juzSizes.reduce((a, b) => a + b), 6236);
    expect(QuranMeta.juzOf(2, 141), 1);
    expect(QuranMeta.juzOf(2, 142), 2);
    expect(QuranMeta.juzOf(78, 1), 30);
    expect(QuranMeta.juzEnd(1), (2, 141));
    expect(QuranMeta.juzEnd(30), (114, 6));
  });

  test('membaca satu juz penuh = tepat 1 juz', () {
    for (var j = 1; j <= 30; j++) {
      final s = QuranMeta.juzStart(j), e = QuranMeta.juzEnd(j);
      expect(QuranMeta.juzEquivalent(s.$1, s.$2, e.$1, e.$2), closeTo(1.0, 1e-9));
    }
  });

  test('30 juz = 1 khatam; mengulang tidak menggandakan', () {
    final logs = <ReadingLog>[];
    for (var j = 1; j <= 29; j++) {
      logs.add(juzLog(day(j), j));
      logs.add(juzLog(day(j), 1)); // mengulang juz 1 setiap hari
    }
    var r = KhatamEngine.compute(logs);
    expect(r.completedCount, 0);
    expect(r.current.coveredJuz, closeTo(29, 1e-9));
    logs.add(juzLog(day(30), 30));
    r = KhatamEngine.compute(logs);
    expect(r.completedCount, 1);
    expect(r.completed.first.endDate, day(30));
    expect(r.current.number, 2);
    expect(r.current.coveredCount, 0);
    // Aktivitas tilawah tetap mencatat pengulangan
    expect(r.totalJuzRead, closeTo(59, 1e-9));
    expect(r.totalUniqueJuz, closeTo(30, 1e-9));
  });

  test('menghapus catatan menghitung ulang progres', () {
    final logs = [for (var j = 1; j <= 30; j++) juzLog(day(j), j)];
    expect(KhatamEngine.compute(logs).completedCount, 1);
    final edited = [...logs]..[10] = logs[10].copyWith(deleted: true);
    final r = KhatamEngine.compute(edited);
    expect(r.completedCount, 0);
    expect(r.current.coveredJuz, closeTo(29, 1e-9));
  });

  test('rentang melingkar An-Nas → Al-Fatihah', () {
    final n = QuranMeta.rangeIndices(114, 1, 1, 7).length;
    expect(n, 6 + 7);
  });

  test('target 36 khatam = 1080 juz', () {
    final t = ReadingTarget(
      id: newId(),
      type: TargetType.khatam,
      amount: 1,
      khatamGoal: 36,
      startDate: day(0),
      status: 'active',
      createdAt: nowIso(),
      updatedAt: nowIso(),
    );
    expect(t.requiredJuz, 1080);
  });

  test('target berdasarkan tanggal menghitung juz/hari', () {
    final t = ReadingTarget(
      id: newId(),
      type: TargetType.date,
      amount: 0,
      khatamGoal: 1,
      startDate: day(0),
      endDate: day(29), // 30 hari
      status: 'active',
      createdAt: nowIso(),
      updatedAt: nowIso(),
    );
    final r = KhatamEngine.compute([]);
    expect(TargetCalc.juzPerDayFor(t, r, day(0)), closeTo(1.0, 1e-9));
  });
}
