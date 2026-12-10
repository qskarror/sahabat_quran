/// Konversi Masehi → Hijriah dengan kalender Hijriah tabular (aritmetika).
/// Bisa berbeda ±1 hari dari rukyat/ketetapan pemerintah; pengguna dapat
/// mengatur koreksi hari di Pengaturan.
class HijriDate {
  HijriDate(this.year, this.month, this.day);
  final int year, month, day;

  static const months = [
    'Muharram', 'Safar', "Rabi'ul Awal", "Rabi'ul Akhir", 'Jumadil Awal',
    'Jumadil Akhir', 'Rajab', "Sya'ban", 'Ramadan', 'Syawal', "Zulqa'dah",
    'Zulhijjah',
  ];

  factory HijriDate.fromDate(DateTime date, {int adjustDays = 0}) {
    final d = DateTime.utc(date.year, date.month, date.day)
        .add(Duration(days: adjustDays));
    // Julian Day Number
    final a = ((14 - d.month) / 12).floor();
    final y = d.year + 4800 - a;
    final m = d.month + 12 * a - 3;
    final jd = d.day +
        ((153 * m + 2) / 5).floor() +
        365 * y +
        (y / 4).floor() -
        (y / 100).floor() +
        (y / 400).floor() -
        32045;
    // Tabular Islamic calendar
    var l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final j = (((10985 - l) / 5316).floor()) * (((50 * l) / 17719).floor()) +
        ((l / 5670).floor()) * (((43 * l) / 15238).floor());
    l = l -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final month = ((24 * l) / 709).floor();
    final day = l - ((709 * month) / 24).floor();
    final year = 30 * n + j - 30;
    return HijriDate(year, month, day);
  }

  @override
  String toString() => '$day ${months[month - 1]} $year H';
}
