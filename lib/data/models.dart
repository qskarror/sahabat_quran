import 'package:uuid/uuid.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();
/// Waktu UTC ISO-8601 berpresisi milidetik tetap (mis. 2026-12-11T05:11:00.123Z)
/// agar bisa dibandingkan sebagai teks secara konsisten di semua platform.
String nowIso() {
  final d = DateTime.now().toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}'
      'T${two(d.hour)}:${two(d.minute)}:${two(d.second)}'
      '.${d.millisecond.toString().padLeft(3, '0')}Z';
}

/// Format tanggal lokal yyyy-MM-dd.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseDateKey(String k) {
  final p = k.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// Semua entitas data pengguna memakai kolom snake_case yang sama
/// (snake_case) + `id` UUID, `updated_at`, `deleted` (soft delete).
abstract class Syncable {
  String get id;
  String get updatedAt;
  Map<String, dynamic> toMap();
}

enum TargetType { juz, pages, minutes, khatam, date }

extension TargetTypeX on TargetType {
  String get label => switch (this) {
        TargetType.juz => 'Juz per hari',
        TargetType.pages => 'Halaman per hari',
        TargetType.minutes => 'Waktu per hari',
        TargetType.khatam => 'Jumlah khatam',
        TargetType.date => 'Berdasarkan tanggal',
      };
}

class ReadingTarget implements Syncable {
  @override
  final String id;
  final TargetType type;

  /// juz: juz/hari, pages: halaman/hari, minutes: menit/hari,
  /// khatam: juz/hari yang diinginkan (opsional), date: tidak dipakai.
  final double amount;
  final int khatamGoal;
  final String startDate; // yyyy-MM-dd
  final String? endDate;
  final String status; // active | paused | archived
  final String? archivedAt; // yyyy-MM-dd
  final String purpose;
  final String createdAt;
  @override
  final String updatedAt;
  final bool deleted;

  ReadingTarget({
    required this.id,
    required this.type,
    required this.amount,
    required this.khatamGoal,
    required this.startDate,
    this.endDate,
    required this.status,
    this.archivedAt,
    this.purpose = '',
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  ReadingTarget copyWith({
    TargetType? type,
    double? amount,
    int? khatamGoal,
    String? startDate,
    String? endDate,
    bool clearEndDate = false,
    String? status,
    String? archivedAt,
    String? purpose,
    bool? deleted,
  }) =>
      ReadingTarget(
        id: id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        khatamGoal: khatamGoal ?? this.khatamGoal,
        startDate: startDate ?? this.startDate,
        endDate: clearEndDate ? null : (endDate ?? this.endDate),
        status: status ?? this.status,
        archivedAt: archivedAt ?? this.archivedAt,
        purpose: purpose ?? this.purpose,
        createdAt: createdAt,
        updatedAt: nowIso(),
        deleted: deleted ?? this.deleted,
      );

  /// Total juz yang dibutuhkan untuk target khatam (mis. 36 × 30 = 1.080).
  int get requiredJuz => khatamGoal * 30;

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'khatam_goal': khatamGoal,
        'start_date': startDate,
        'end_date': endDate,
        'status': status,
        'archived_at': archivedAt,
        'purpose': purpose,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted': deleted ? 1 : 0,
      };

  factory ReadingTarget.fromMap(Map<String, dynamic> m) => ReadingTarget(
        id: m['id'] as String,
        type: TargetType.values.byName(m['type'] as String),
        amount: (m['amount'] as num).toDouble(),
        khatamGoal: (m['khatam_goal'] as num).toInt(),
        startDate: m['start_date'] as String,
        endDate: m['end_date'] as String?,
        status: m['status'] as String,
        archivedAt: m['archived_at'] as String?,
        purpose: (m['purpose'] as String?) ?? '',
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        deleted: _b(m['deleted']),
      );
}

class ReadingLog implements Syncable {
  @override
  final String id;
  final String date; // yyyy-MM-dd (tanggal lokal)
  final String time; // HH:mm
  final int surahStart, ayahStart, surahEnd, ayahEnd;
  final double? pages; // diisi pengguna; null = perkiraan otomatis
  final int? minutes;
  final String source; // manual | app
  final String note;
  final String createdAt;
  @override
  final String updatedAt;
  final bool deleted;

  ReadingLog({
    required this.id,
    required this.date,
    required this.time,
    required this.surahStart,
    required this.ayahStart,
    required this.surahEnd,
    required this.ayahEnd,
    this.pages,
    this.minutes,
    this.source = 'manual',
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  ReadingLog copyWith({
    String? date,
    String? time,
    int? surahStart,
    int? ayahStart,
    int? surahEnd,
    int? ayahEnd,
    double? pages,
    bool clearPages = false,
    int? minutes,
    bool clearMinutes = false,
    String? note,
    bool? deleted,
  }) =>
      ReadingLog(
        id: id,
        date: date ?? this.date,
        time: time ?? this.time,
        surahStart: surahStart ?? this.surahStart,
        ayahStart: ayahStart ?? this.ayahStart,
        surahEnd: surahEnd ?? this.surahEnd,
        ayahEnd: ayahEnd ?? this.ayahEnd,
        pages: clearPages ? null : (pages ?? this.pages),
        minutes: clearMinutes ? null : (minutes ?? this.minutes),
        source: source,
        note: note ?? this.note,
        createdAt: createdAt,
        updatedAt: nowIso(),
        deleted: deleted ?? this.deleted,
      );

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date,
        'time': time,
        'surah_start': surahStart,
        'ayah_start': ayahStart,
        'surah_end': surahEnd,
        'ayah_end': ayahEnd,
        'pages': pages,
        'minutes': minutes,
        'source': source,
        'note': note,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted': deleted ? 1 : 0,
      };

  factory ReadingLog.fromMap(Map<String, dynamic> m) => ReadingLog(
        id: m['id'] as String,
        date: m['date'] as String,
        time: (m['time'] as String?) ?? '00:00',
        surahStart: (m['surah_start'] as num).toInt(),
        ayahStart: (m['ayah_start'] as num).toInt(),
        surahEnd: (m['surah_end'] as num).toInt(),
        ayahEnd: (m['ayah_end'] as num).toInt(),
        pages: (m['pages'] as num?)?.toDouble(),
        minutes: (m['minutes'] as num?)?.toInt(),
        source: (m['source'] as String?) ?? 'manual',
        note: (m['note'] as String?) ?? '',
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        deleted: _b(m['deleted']),
      );
}

class Bookmark implements Syncable {
  @override
  final String id;
  final int surah, ayah;
  final String label;
  final String createdAt;
  @override
  final String updatedAt;
  final bool deleted;

  Bookmark({
    required this.id,
    required this.surah,
    required this.ayah,
    this.label = '',
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  Bookmark markDeleted() => Bookmark(
      id: id,
      surah: surah,
      ayah: ayah,
      label: label,
      createdAt: createdAt,
      updatedAt: nowIso(),
      deleted: true);

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'surah': surah,
        'ayah': ayah,
        'label': label,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted': deleted ? 1 : 0,
      };

  factory Bookmark.fromMap(Map<String, dynamic> m) => Bookmark(
        id: m['id'] as String,
        surah: (m['surah'] as num).toInt(),
        ayah: (m['ayah'] as num).toInt(),
        label: (m['label'] as String?) ?? '',
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        deleted: _b(m['deleted']),
      );
}

/// Catatan tadabbur. Privat secara default.
class TadabburNote implements Syncable {
  static const categories = {
    'kesan': 'Ayat yang berkesan',
    'pelajaran': 'Pelajaran',
    'refleksi': 'Refleksi pribadi',
    'amal': 'Ingin diamalkan',
    'doa': 'Doa pribadi',
  };

  @override
  final String id;
  final int? surah, ayah;
  final String category;
  final String title;
  final String body;
  final String createdAt;
  @override
  final String updatedAt;
  final bool deleted;

  TadabburNote({
    required this.id,
    this.surah,
    this.ayah,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
    this.deleted = false,
  });

  TadabburNote copyWith(
          {int? surah,
          int? ayah,
          String? category,
          String? title,
          String? body,
          bool? deleted}) =>
      TadabburNote(
        id: id,
        surah: surah ?? this.surah,
        ayah: ayah ?? this.ayah,
        category: category ?? this.category,
        title: title ?? this.title,
        body: body ?? this.body,
        createdAt: createdAt,
        updatedAt: nowIso(),
        deleted: deleted ?? this.deleted,
      );

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'surah': surah,
        'ayah': ayah,
        'category': category,
        'title': title,
        'body': body,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted': deleted ? 1 : 0,
      };

  factory TadabburNote.fromMap(Map<String, dynamic> m) => TadabburNote(
        id: m['id'] as String,
        surah: (m['surah'] as num?)?.toInt(),
        ayah: (m['ayah'] as num?)?.toInt(),
        category: (m['category'] as String?) ?? 'refleksi',
        title: (m['title'] as String?) ?? '',
        body: (m['body'] as String?) ?? '',
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
        deleted: _b(m['deleted']),
      );
}

bool _b(dynamic v) => v == true || v == 1;
