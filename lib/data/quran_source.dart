import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'local_db.dart';
import 'quran_meta.dart';

class Ayah {
  Ayah(this.surah, this.number, this.arabic, this.translation);
  final int surah;
  final int number;
  final String arabic;
  final String translation;
}

class SurahText {
  SurahText(this.surah, this.ayat, this.source);
  final int surah;
  final List<Ayah> ayat;
  final String source; // keterangan sumber untuk ditampilkan
}

class QuranLoadException implements Exception {
  QuranLoadException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Sumber teks Al-Qur'an. TIDAK ADA teks ayat yang dibuat oleh AI.
///
/// Urutan sumber:
/// 1. Berkas Tanzil yang dibundel di `assets/quran/` (disarankan untuk rilis):
///    - quran-uthmani.txt  (Tanzil Quran Text, format "surah|ayat|teks")
///    - id.indonesian.txt  (terjemahan Kemenag dari tanzil.net/trans/, format sama)
/// 2. Jika tidak ada, API equran.id v2 (teks & terjemahan Kemenag RI),
///    lalu disimpan di SQLite agar bisa dibaca offline.
///
/// Setiap surah yang dimuat diverifikasi jumlah ayatnya terhadap metadata
/// (QuranMeta). Jika tidak cocok, surah ditolak.
class QuranSource {
  QuranSource(this.db);
  final LocalDb db;

  static const equranBase = 'https://equran.id/api/v2';

  Map<int, List<String>>? _tanzilArabic;
  Map<int, List<String>>? _tanzilTrans;
  bool _tanzilChecked = false;
  final Map<int, SurahText> _mem = {};

  Future<Map<int, List<String>>?> _loadTanzilFile(String asset) async {
    try {
      final raw = await rootBundle.loadString(asset);
      final map = <int, List<String>>{};
      for (final line in const LineSplitter().convert(raw)) {
        if (line.isEmpty || line.startsWith('#')) continue;
        final parts = line.split('|');
        if (parts.length < 3) continue;
        final s = int.parse(parts[0]);
        final a = int.parse(parts[1]);
        final text = parts.sublist(2).join('|');
        final list = map.putIfAbsent(s, () => []);
        if (list.length != a - 1) {
          throw QuranLoadException('Urutan ayat tidak valid di $asset ($s:$a)');
        }
        list.add(text);
      }
      for (var s = 1; s <= 114; s++) {
        if (!QuranMeta.verifyAyahCount(s, map[s]?.length ?? -1)) {
          throw QuranLoadException('Jumlah ayat surah $s di $asset tidak cocok');
        }
      }
      return map;
    } on QuranLoadException {
      rethrow;
    } catch (_) {
      return null; // berkas tidak dibundel
    }
  }

  Future<bool> hasBundledTanzil() async {
    if (!_tanzilChecked) {
      _tanzilChecked = true;
      _tanzilArabic = await _loadTanzilFile('assets/quran/quran-uthmani.txt');
      if (_tanzilArabic != null) {
        _tanzilTrans = await _loadTanzilFile('assets/quran/id.indonesian.txt');
      }
    }
    return _tanzilArabic != null;
  }

  Future<bool> isAvailableOffline(int surah) async =>
      _mem.containsKey(surah) ||
      await hasBundledTanzil() ||
      (await db.cachedSurah(surah)) != null;

  Future<SurahText> surah(int n) async {
    if (_mem[n] != null) return _mem[n]!;
    if (await hasBundledTanzil()) {
      final ar = _tanzilArabic![n]!;
      final tr = _tanzilTrans?[n];
      final res = SurahText(
        n,
        [
          for (var i = 0; i < ar.length; i++)
            Ayah(n, i + 1, ar[i], tr != null ? tr[i] : ''),
        ],
        'Teks: Tanzil Quran Text (tanzil.net)'
        '${tr != null ? ' · Terjemahan: Kemenag RI via tanzil.net' : ''}',
      );
      return _mem[n] = res;
    }
    final cached = await db.cachedSurah(n);
    if (cached != null) {
      final res = _parseEquran(n, cached);
      if (res != null) return _mem[n] = res;
    }
    final http.Response resp;
    try {
      resp = await http
          .get(Uri.parse('$equranBase/surat/$n'))
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw QuranLoadException(
          'Surah ini belum tersimpan untuk offline. Sambungkan internet sekali untuk mengunduhnya.');
    }
    if (resp.statusCode != 200) {
      throw QuranLoadException('Gagal memuat surah (HTTP ${resp.statusCode}).');
    }
    final body = utf8.decode(resp.bodyBytes);
    final res = _parseEquran(n, body);
    if (res == null) {
      throw QuranLoadException(
          'Data surah $n dari sumber tidak lolos verifikasi. Dibatalkan demi akurasi.');
    }
    await db.cacheSurah(n, 'equran.id', body);
    return _mem[n] = res;
  }

  SurahText? _parseEquran(int n, String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>;
      if ((data['nomor'] as num).toInt() != n) return null;
      final list = (data['ayat'] as List).cast<Map<String, dynamic>>();
      if (!QuranMeta.verifyAyahCount(n, list.length)) return null;
      final ayat = <Ayah>[];
      for (var i = 0; i < list.length; i++) {
        final a = list[i];
        if ((a['nomorAyat'] as num).toInt() != i + 1) return null;
        ayat.add(Ayah(n, i + 1, a['teksArab'] as String,
            (a['teksIndonesia'] as String?) ?? ''));
      }
      return SurahText(n, ayat, 'Teks & terjemahan: Kemenag RI via equran.id');
    } catch (_) {
      return null;
    }
  }

  /// Unduh semua surah untuk offline (hanya mode API).
  Stream<int> downloadAll() async* {
    for (var s = 1; s <= 114; s++) {
      try {
        await surah(s);
      } catch (_) {}
      yield s;
    }
  }
}

/// Qari & audio per ayat dari everyayah.com (pola: <folder>/<SSSAAA>.mp3).
/// Pastikan izin/ketentuan penggunaan audio diperiksa sebelum rilis.
class Reciter {
  const Reciter(this.id, this.name, this.folder);
  final String id;
  final String name;
  final String folder;

  static const all = [
    Reciter('alafasy', 'Mishary Rashid Alafasy', 'Alafasy_128kbps'),
    Reciter('husary', 'Mahmoud Khalil Al-Husary', 'Husary_128kbps'),
    Reciter('minshawy', 'Muhammad Siddiq Al-Minshawi', 'Minshawy_Murattal_128kbps'),
    Reciter('abdulbasit', 'Abdul Basit (Murattal)', 'Abdul_Basit_Murattal_192kbps'),
    Reciter('sudais', 'Abdurrahman As-Sudais', 'Abdurrahmaan_As-Sudais_192kbps'),
  ];

  static Reciter byId(String? id) =>
      all.firstWhere((r) => r.id == id, orElse: () => all.first);

  String ayahUrl(int surah, int ayah) =>
      'https://everyayah.com/data/$folder/${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';
}
