import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_khatam/data/mushaf_data.dart';
import 'package:sahabat_khatam/data/quran_meta.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('data mushaf 604 halaman lengkap & konsisten', () async {
    final m = await MushafData.load();
    expect(m.pages.length, 604);
    for (var p = 3; p <= 604; p++) {
      expect(m.pages[p - 1].length, 15, reason: 'halaman $p');
    }
    // Semua ayat ada, berurutan.
    var prev = -1;
    for (final pg in m.pages) {
      for (final l in pg) {
        for (final w in l.words) {
          expect(w.index >= prev, isTrue);
          prev = w.index;
        }
      }
    }
    expect(prev, QuranMeta.totalAyat - 1);
    // Kepala surah 1..114 berurutan.
    final heads = [
      for (final pg in m.pages)
        for (final l in pg)
          if (l.type == LineType.header) l.surah
    ];
    expect(heads, List.generate(114, (i) => i + 1));
  });

  test('halaman acuan', () async {
    final m = await MushafData.load();
    expect(m.pageOf(1, 1), 1);
    expect(m.pageOf(2, 255), 42);
    expect(m.pageOf(36, 1), 440);
    expect(m.pageOf(82, 1), 587);
    expect(m.lastAyah(604), (114, 6));
    for (var j = 1; j <= 30; j++) {
      final st = QuranMeta.juzStart(j);
      expect(MushafData.juzStartPage(j), m.pageOf(st.$1, st.$2), reason: 'juz $j');
    }
    expect(m.basmala.isNotEmpty, isTrue);
  });
}
