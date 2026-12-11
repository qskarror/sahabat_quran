import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'local_db.dart';
import 'quran_meta.dart';

/// Mushaf Madinah cetakan 1405 H (QCF V1), 604 halaman × 15 baris.
///
/// - Tata letak & kode glyph: assets/mushaf/pages_v1.json (diverifikasi oleh
///   tool/build_mushaf.py: 6.236 ayat berurutan, 114 kepala surah,
///   112 basmalah, semua glyph ada di font halamannya).
/// - Font tiap halaman (QCF V1, King Fahd Complex) diunduh sekali dari
///   repositori sumber terbuka quran.com lalu disimpan di SQLite (offline).
class MushafWord {
  const MushafWord(this.surah, this.ayah, this.glyph);
  final int surah, ayah;
  final String glyph;
  int get index => QuranMeta.globalIndex(surah, ayah);
}

enum LineType { header, basmala, text }

class MushafLine {
  const MushafLine(this.type, {this.surah = 0, this.words = const []});
  final LineType type;
  final int surah;
  final List<MushafWord> words;
}

class MushafData {
  MushafData._(this.pages, this._ayahPage);

  static const totalPages = 604;
  static const fontCommit = '4e2473e7fc659554f493234833f2466146a0c5b4';
  static String fontUrl(int page) =>
      'https://raw.githubusercontent.com/quran/quran.com-frontend-next/$fontCommit/public/fonts/quran/hafs/v1/ttf/p$page.ttf';

  /// Basmalah = glyph ayat Al-Fatihah:1 tanpa tanda nomor ayat,
  /// dirender dengan font halaman 1 (kaligrafi asli mushaf).
  late final String basmala = () {
    final g = pages[0]
        .expand((l) => l.words)
        .where((w) => w.surah == 1 && w.ayah == 1)
        .map((w) => w.glyph)
        .join();
    return g.substring(0, g.length - 1);
  }();
  static const basmalaPage = 1;

  final List<List<MushafLine>> pages; // index 0 = halaman 1
  final Uint16List _ayahPage; // index global ayat → halaman

  static MushafData? _instance;
  static Future<MushafData>? _loading;

  static Future<MushafData> load() {
    if (_instance != null) return Future.value(_instance!);
    return _loading ??= () async {
      final raw = await rootBundle.loadString('assets/mushaf/pages_v1.json');
      final data = await compute(_parse, raw);
      _instance = data;
      return data;
    }();
  }

  static MushafData _parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final pages = <List<MushafLine>>[];
    final ayahPage = Uint16List(QuranMeta.totalAyat);
    final seen = Uint8List(QuranMeta.totalAyat);
    var p = 0;
    for (final pg in (j['pages'] as List)) {
      p++;
      final lines = <MushafLine>[];
      for (final l in (pg as List)) {
        final t = l[0] as String;
        if (t == 'h') {
          lines.add(MushafLine(LineType.header, surah: l[1] as int));
        } else if (t == 'b') {
          lines.add(const MushafLine(LineType.basmala));
        } else {
          final words = <MushafWord>[];
          for (final w in (l[1] as List)) {
            final mw = MushafWord(w[0] as int, w[1] as int, w[2] as String);
            words.add(mw);
            final i = mw.index;
            if (seen[i] == 0) {
              seen[i] = 1;
              ayahPage[i] = p;
            }
          }
          lines.add(MushafLine(LineType.text, words: words));
        }
      }
      pages.add(lines);
    }
    if (pages.length != totalPages || seen.contains(0)) {
      throw StateError('Data mushaf tidak lengkap');
    }
    return MushafData._(pages, ayahPage);
  }

  /// Halaman tempat ayat dimulai.
  int pageOf(int surah, int ayah) => _ayahPage[QuranMeta.globalIndex(surah, ayah)];

  /// Halaman awal tiap juz (diturunkan dari data tata letak; dicek di test).
  static const _juzPages = [
    1, 22, 42, 62, 82, 102, 121, 142, 162, 182, 201, 222, 242, 262, 282,
    302, 322, 342, 362, 382, 402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
  ];
  static int juzStartPage(int juz) => _juzPages[juz - 1];

  Iterable<MushafWord> _words(int page) sync* {
    for (final l in pages[page - 1]) {
      yield* l.words;
    }
  }

  (int, int) firstAyah(int page) {
    final w = _words(page).first;
    return (w.surah, w.ayah);
  }

  (int, int) lastAyah(int page) {
    final w = _words(page).last;
    return (w.surah, w.ayah);
  }

  /// Ayat-ayat yang (sebagian) ada di halaman ini, urut.
  List<(int, int)> ayatOn(int page) {
    final res = <(int, int)>[];
    for (final w in _words(page)) {
      if (res.isEmpty || res.last != (w.surah, w.ayah)) res.add((w.surah, w.ayah));
    }
    return res;
  }

  // ---------------- font halaman ----------------
  static final Set<int> _loadedFonts = {};
  static final Map<int, Future<void>> _pending = {};

  static String fontFamily(int page) => 'QCF_P${page.toString().padLeft(3, '0')}';
  static bool isFontLoaded(int page) => _loadedFonts.contains(page);

  /// Memuat font halaman: dari SQLite bila sudah ada, jika belum diunduh.
  static Future<void> ensureFont(LocalDb db, int page) {
    if (_loadedFonts.contains(page)) return Future.value();
    return _pending[page] ??= () async {
      try {
        var bytes = await db.cachedFont(page);
        if (bytes == null) {
          final r = await http.get(Uri.parse(fontUrl(page))).timeout(const Duration(seconds: 30));
          if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
          bytes = r.bodyBytes;
          await db.cacheFont(page, bytes);
        }
        final loader = FontLoader(fontFamily(page))
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        _loadedFonts.add(page);
      } finally {
        _pending.remove(page);
      }
    }();
  }
}
