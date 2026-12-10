// Metadata struktur Al-Qur'an (BUKAN teks ayat).
// Jumlah ayat per surah dan batas awal juz mengikuti metadata Tanzil
// (tanzil.net/res/text/metadata), total 6.236 ayat.
// Teks ayat & terjemahan TIDAK disimpan di sini; diambil dari sumber
// tepercaya (lihat quran_api.dart) dan dicocokkan dengan metadata ini
// saat dimuat (QuranMeta.verifyAyahCount).

class QuranMeta {
  static const int totalAyat = 6236;
  static const int totalJuz = 30;

  /// Perkiraan halaman per juz pada mushaf standar Madinah 604 halaman.
  /// Dipakai hanya untuk *perkiraan* halaman bila pengguna tidak mengisi.
  static const double pagesPerJuz = 604 / 30;

  static const List<int> ayahCounts = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
    111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73,
    54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60,
    49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52,
    44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19,
    26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3,
    6, 3, 5, 4, 5, 6,
  ];

  static const List<String> surahNames = [
    "Al-Fatihah", "Al-Baqarah", "Ali 'Imran", "An-Nisa'", "Al-Ma'idah",
    "Al-An'am", "Al-A'raf", "Al-Anfal", "At-Taubah", "Yunus", "Hud", "Yusuf",
    "Ar-Ra'd", "Ibrahim", "Al-Hijr", "An-Nahl", "Al-Isra'", "Al-Kahf",
    "Maryam", "Taha", "Al-Anbiya'", "Al-Hajj", "Al-Mu'minun", "An-Nur",
    "Al-Furqan", "Asy-Syu'ara'", "An-Naml", "Al-Qasas", "Al-'Ankabut",
    "Ar-Rum", "Luqman", "As-Sajdah", "Al-Ahzab", "Saba'", "Fatir", "Yasin",
    "As-Saffat", "Sad", "Az-Zumar", "Gafir", "Fussilat", "Asy-Syura",
    "Az-Zukhruf", "Ad-Dukhan", "Al-Jasiyah", "Al-Ahqaf", "Muhammad",
    "Al-Fath", "Al-Hujurat", "Qaf", "Az-Zariyat", "At-Tur", "An-Najm",
    "Al-Qamar", "Ar-Rahman", "Al-Waqi'ah", "Al-Hadid", "Al-Mujadalah",
    "Al-Hasyr", "Al-Mumtahanah", "As-Saff", "Al-Jumu'ah", "Al-Munafiqun",
    "At-Tagabun", "At-Talaq", "At-Tahrim", "Al-Mulk", "Al-Qalam",
    "Al-Haqqah", "Al-Ma'arij", "Nuh", "Al-Jinn", "Al-Muzzammil",
    "Al-Muddassir", "Al-Qiyamah", "Al-Insan", "Al-Mursalat", "An-Naba'",
    "An-Nazi'at", "'Abasa", "At-Takwir", "Al-Infitar", "Al-Mutaffifin",
    "Al-Insyiqaq", "Al-Buruj", "At-Tariq", "Al-A'la", "Al-Gasyiyah",
    "Al-Fajr", "Al-Balad", "Asy-Syams", "Al-Lail", "Ad-Duha", "Asy-Syarh",
    "At-Tin", "Al-'Alaq", "Al-Qadr", "Al-Bayyinah", "Az-Zalzalah",
    "Al-'Adiyat", "Al-Qari'ah", "At-Takasur", "Al-'Asr", "Al-Humazah",
    "Al-Fil", "Quraisy", "Al-Ma'un", "Al-Kausar", "Al-Kafirun", "An-Nasr",
    "Al-Lahab", "Al-Ikhlas", "Al-Falaq", "An-Nas",
  ];

  /// Awal setiap juz: [surah, ayat].
  static const List<List<int>> juzStarts = [
    [1, 1], [2, 142], [2, 253], [3, 93], [4, 24], [4, 148], [5, 82],
    [6, 111], [7, 88], [8, 41], [9, 93], [11, 6], [12, 53], [15, 1],
    [17, 1], [18, 75], [21, 1], [23, 1], [25, 21], [27, 56], [29, 46],
    [33, 31], [36, 28], [39, 32], [41, 47], [46, 1], [51, 31], [58, 1],
    [67, 1], [78, 1],
  ];

  static final List<int> _surahOffset = _buildOffsets();
  static List<int> _buildOffsets() {
    final o = <int>[0];
    for (final c in ayahCounts) {
      o.add(o.last + c);
    }
    return o; // panjang 115; o[s-1] = index global ayat pertama surah s
  }

  static final List<int> _juzStartIndex =
      juzStarts.map((e) => _surahOffset[e[0] - 1] + e[1] - 1).toList();

  /// Ukuran (jumlah ayat) setiap juz.
  static final List<int> juzSizes = List.generate(30, (j) {
    final start = _juzStartIndex[j];
    final end = j == 29 ? totalAyat : _juzStartIndex[j + 1];
    return end - start;
  });

  static bool isValid(int surah, int ayah) =>
      surah >= 1 && surah <= 114 && ayah >= 1 && ayah <= ayahCounts[surah - 1];

  /// Index global 0..6235.
  static int globalIndex(int surah, int ayah) {
    assert(isValid(surah, ayah));
    return _surahOffset[surah - 1] + ayah - 1;
  }

  static (int, int) fromGlobal(int index) {
    var s = 1;
    while (s < 114 && _surahOffset[s] <= index) {
      s++;
    }
    return (s, index - _surahOffset[s - 1] + 1);
  }

  /// Juz (1..30) untuk index global.
  static int juzOfIndex(int index) {
    var j = 0;
    while (j < 29 && _juzStartIndex[j + 1] <= index) {
      j++;
    }
    return j + 1;
  }

  static int juzOf(int surah, int ayah) => juzOfIndex(globalIndex(surah, ayah));

  static (int, int) juzStart(int juz) =>
      (juzStarts[juz - 1][0], juzStarts[juz - 1][1]);

  static (int, int) juzEnd(int juz) => juz == 30
      ? (114, 6)
      : fromGlobal(_juzStartIndex[juz] - 1);

  /// Daftar index global dari rentang bacaan (inklusif).
  /// Jika akhir < awal, dianggap melingkar (lanjut dari An-Nas ke Al-Fatihah).
  static Iterable<int> rangeIndices(int s1, int a1, int s2, int a2) sync* {
    final start = globalIndex(s1, a1);
    final end = globalIndex(s2, a2);
    if (end >= start) {
      for (var i = start; i <= end; i++) {
        yield i;
      }
    } else {
      for (var i = start; i < totalAyat; i++) {
        yield i;
      }
      for (var i = 0; i <= end; i++) {
        yield i;
      }
    }
  }

  /// Nilai setara-juz satu ayat (1/jumlah ayat dalam juz-nya), sehingga
  /// membaca satu juz penuh = tepat 1,0 juz.
  static double juzWeight(int index) => 1.0 / juzSizes[juzOfIndex(index) - 1];

  /// Setara-juz dari rentang (termasuk pengulangan, untuk aktivitas tilawah).
  static double juzEquivalent(int s1, int a1, int s2, int a2) {
    var sum = 0.0;
    for (final i in rangeIndices(s1, a1, s2, a2)) {
      sum += juzWeight(i);
    }
    return sum;
  }

  /// Validasi jumlah ayat dari sumber teks terhadap metadata.
  static bool verifyAyahCount(int surah, int count) =>
      surah >= 1 && surah <= 114 && ayahCounts[surah - 1] == count;
}
