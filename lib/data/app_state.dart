import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../domain/khatam_engine.dart';
import '../domain/target_calc.dart';
import 'local_db.dart';
import 'models.dart';
import 'quran_meta.dart';
import 'quran_source.dart';

class Reminder {
  Reminder(this.id, this.label, this.hour, this.minute, this.enabled, this.message);
  final String id;
  String label;
  int hour, minute;
  bool enabled;
  String message;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
        'message': message,
      };
  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
      j['id'] as String,
      j['label'] as String,
      j['hour'] as int,
      j['minute'] as int,
      j['enabled'] as bool,
      (j['message'] as String?) ?? '');
}

class Settings {
  String displayName = '';
  bool? darkMode; // null = ikuti sistem
  double arabicSize = 28;
  double translationSize = 15;
  bool showTranslation = true;
  String reciter = 'alafasy';
  int hijriAdjust = 0;
  int? lastSurah, lastAyah;
  int? lastPage;
  bool calendarHijri = false;
  bool stopAtSurahEnd = false;
  List<Reminder> reminders = [
    Reminder('subuh', 'Setelah Subuh', 5, 15, true,
        'Yuk, sapa Al-Qur\'an pagi ini walau sedikit.'),
    Reminder('isya', 'Setelah Isya', 19, 45, false,
        'Sebelum istirahat, luangkan waktu bersama Al-Qur\'an.'),
  ];

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'darkMode': darkMode,
        'arabicSize': arabicSize,
        'translationSize': translationSize,
        'showTranslation': showTranslation,
        'reciter': reciter,
        'hijriAdjust': hijriAdjust,
        'lastSurah': lastSurah,
        'lastAyah': lastAyah,
        'lastPage': lastPage,
        'calendarHijri': calendarHijri,
        'stopAtSurahEnd': stopAtSurahEnd,
        'reminders': reminders.map((r) => r.toJson()).toList(),
      };

  void load(Map<String, dynamic> j) {
    displayName = (j['displayName'] as String?) ?? '';
    darkMode = j['darkMode'] as bool?;
    arabicSize = (j['arabicSize'] as num?)?.toDouble() ?? 28;
    translationSize = (j['translationSize'] as num?)?.toDouble() ?? 15;
    showTranslation = (j['showTranslation'] as bool?) ?? true;
    reciter = (j['reciter'] as String?) ?? 'alafasy';
    hijriAdjust = (j['hijriAdjust'] as int?) ?? 0;
    lastSurah = j['lastSurah'] as int?;
    lastAyah = j['lastAyah'] as int?;
    lastPage = j['lastPage'] as int?;
    calendarHijri = (j['calendarHijri'] as bool?) ?? false;
    stopAtSurahEnd = (j['stopAtSurahEnd'] as bool?) ?? false;
    final r = j['reminders'] as List?;
    if (r != null) {
      reminders = r.map((e) => Reminder.fromJson(Map<String, dynamic>.from(e))).toList();
    }
  }
}

/// State utama aplikasi. Semua data tersimpan di SQLite pada perangkat ini
/// (tanpa akun, tanpa server). Pindah perangkat: Backup → Pulihkan.
class AppState extends ChangeNotifier {
  AppState._(this.db) : quran = QuranSource(db);

  final LocalDb db;
  final QuranSource quran;
  final settings = Settings();

  List<ReadingTarget> targets = [];
  List<ReadingLog> logs = [];
  List<Bookmark> bookmarks = [];
  List<TadabburNote> notes = [];
  late KhatamResult result;


  static Future<AppState> create() async {
    final db = await LocalDb.open();
    final s = AppState._(db);
    await s._loadAll();
    return s;
  }

  Future<void> _loadAll() async {
    targets = (await db.all('reading_targets')).map(ReadingTarget.fromMap).toList();
    logs = (await db.all('reading_logs')).map(ReadingLog.fromMap).toList();
    bookmarks = (await db.all('bookmarks')).map(Bookmark.fromMap).toList();
    notes = (await db.all('tadabbur_notes')).map(TadabburNote.fromMap).toList();
    final st = await db.getKv('settings');
    if (st != null) settings.load(jsonDecode(st) as Map<String, dynamic>);
    if (targets.where((t) => !t.deleted).isEmpty) {
      // Konfigurasi awal: 1 juz per hari, berkelanjutan, untuk istiqamah.
      final t = ReadingTarget(
        id: newId(),
        type: TargetType.juz,
        amount: 1,
        khatamGoal: 1,
        startDate: today,
        status: 'active',
        purpose: 'Meningkatkan istiqamah',
        createdAt: nowIso(),
        updatedAt: nowIso(),
      );
      await db.upsertLocal('reading_targets', t.toMap());
      targets.add(t);
    }
    _recompute();
  }

  void _recompute() {
    result = KhatamEngine.compute(logs);
  }

  Future<void> _changed() async {
    _recompute();
    notifyListeners();
  }

  String get today => dateKey(DateTime.now());

  String get greetingName =>
      settings.displayName.isNotEmpty ? settings.displayName : 'Sahabat';

  // ---------------- pengaturan ----------------
  Future<void> saveSettings() async {
    await db.setKv('settings', jsonEncode(settings.toJson()));
    notifyListeners();
  }

  Future<void> setLastPage(int page) async {
    settings.lastPage = page;
    await db.setKv('settings', jsonEncode(settings.toJson()));
    notifyListeners();
  }

  Future<void> setLastRead(int surah, int ayah, {int? page}) async {
    settings.lastSurah = surah;
    settings.lastAyah = ayah;
    if (page != null) settings.lastPage = page;
    await db.setKv('settings', jsonEncode(settings.toJson()));
    notifyListeners();
  }

  Reminder? get nextReminder {
    final now = DateTime.now();
    final mins = now.hour * 60 + now.minute;
    final enabled = settings.reminders.where((r) => r.enabled).toList();
    if (enabled.isEmpty) return null;
    enabled.sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    return enabled.firstWhere((r) => r.hour * 60 + r.minute > mins,
        orElse: () => enabled.first);
  }

  // ---------------- target ----------------
  ReadingTarget? get activeTarget {
    final list = targets
        .where((t) => !t.deleted && (t.status == 'active' || t.status == 'paused'))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.isEmpty ? null : list.first;
  }

  List<ReadingTarget> get targetHistory => targets
      .where((t) => !t.deleted && t.status == 'archived')
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Membuat target baru; target lama diarsipkan (riwayat tetap tersimpan,
  /// catatan bacaan tidak tersentuh).
  Future<void> createTarget(ReadingTarget t) async {
    final old = activeTarget;
    if (old != null) {
      final archived = old.copyWith(status: 'archived', archivedAt: t.startDate);
      await _saveTarget(archived);
    }
    await _saveTarget(t);
    await _changed();
  }

  Future<void> updateTarget(ReadingTarget t) async {
    await _saveTarget(t);
    await _changed();
  }

  Future<void> setTargetPaused(bool paused) async {
    final t = activeTarget;
    if (t == null) return;
    await _saveTarget(t.copyWith(status: paused ? 'paused' : 'active'));
    await _changed();
  }

  Future<void> _saveTarget(ReadingTarget t) async {
    await db.upsertLocal('reading_targets', t.toMap());
    final i = targets.indexWhere((e) => e.id == t.id);
    if (i >= 0) {
      targets[i] = t;
    } else {
      targets.add(t);
    }
  }

  DailyTarget? get todayTarget {
    final t = activeTarget;
    if (t == null || t.status == 'paused') return null;
    return TargetCalc.daily(t, result, today, today);
  }

  // ---------------- catatan bacaan ----------------
  List<ReadingLog> get activeLogs =>
      logs.where((l) => !l.deleted).toList()
        ..sort((a, b) {
          final c = b.date.compareTo(a.date);
          return c != 0 ? c : b.time.compareTo(a.time);
        });

  Future<void> saveLog(ReadingLog l) async {
    if (!QuranMeta.isValid(l.surahStart, l.ayahStart) ||
        !QuranMeta.isValid(l.surahEnd, l.ayahEnd)) {
      throw ArgumentError('Surah/ayat tidak valid');
    }
    await db.upsertLocal('reading_logs', l.toMap());
    final i = logs.indexWhere((e) => e.id == l.id);
    if (i >= 0) {
      logs[i] = l;
    } else {
      logs.add(l);
    }
    await _changed();
  }

  Future<void> deleteLog(ReadingLog l) => saveLog(l.copyWith(deleted: true));

  /// Ayat berikutnya setelah posisi terakhir pada putaran khatam berjalan
  /// (untuk mengisi otomatis form catatan).
  (int, int) suggestedStart() {
    final active = activeLogs;
    if (active.isEmpty) return (1, 1);
    final last = active.first;
    final idx = QuranMeta.globalIndex(last.surahEnd, last.ayahEnd);
    return QuranMeta.fromGlobal((idx + 1) % QuranMeta.totalAyat);
  }

  // ---------------- bookmark ----------------
  List<Bookmark> get activeBookmarks =>
      bookmarks.where((b) => !b.deleted).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Bookmark? bookmarkAt(int s, int a) {
    for (final b in bookmarks) {
      if (!b.deleted && b.surah == s && b.ayah == a) return b;
    }
    return null;
  }

  Future<void> toggleBookmark(int s, int a) async {
    final existing = bookmarkAt(s, a);
    final Bookmark b;
    if (existing != null) {
      b = existing.markDeleted();
    } else {
      b = Bookmark(
          id: newId(),
          surah: s,
          ayah: a,
          label: '${QuranMeta.surahNames[s - 1]} : $a',
          createdAt: nowIso(),
          updatedAt: nowIso());
    }
    await db.upsertLocal('bookmarks', b.toMap());
    final i = bookmarks.indexWhere((e) => e.id == b.id);
    if (i >= 0) {
      bookmarks[i] = b;
    } else {
      bookmarks.add(b);
    }
    await _changed();
  }

  // ---------------- tadabbur ----------------
  List<TadabburNote> get activeNotes =>
      notes.where((n) => !n.deleted).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Future<void> saveNote(TadabburNote n) async {
    await db.upsertLocal('tadabbur_notes', n.toMap());
    final i = notes.indexWhere((e) => e.id == n.id);
    if (i >= 0) {
      notes[i] = n;
    } else {
      notes.add(n);
    }
    await _changed();
  }

  // ---------------- backup & ekspor ----------------
  String exportBackupJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'sahabat_khatam',
        'version': 1,
        'exported_at': nowIso(),
        'reading_targets': targets.map((e) => e.toMap()).toList(),
        'reading_logs': logs.map((e) => e.toMap()).toList(),
        'bookmarks': bookmarks.map((e) => e.toMap()).toList(),
        'tadabbur_notes': notes.map((e) => e.toMap()).toList(),
        'settings': settings.toJson(),
      });

  /// Pulihkan dari backup. Digabung berdasarkan UUID (versi terbaru menang),
  /// sehingga memulihkan berkali-kali tidak menggandakan catatan.
  Future<int> restoreBackupJson(String raw) async {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['app'] != 'sahabat_khatam') {
      throw const FormatException('Bukan berkas backup Sahabat Khatam');
    }
    var n = 0;
    for (final table in LocalDb.syncTables) {
      for (final r in (j[table] as List? ?? [])) {
        final m = Map<String, dynamic>.from(r as Map);
        if (await db.upsertRemote(table, m)) n++;
      }
    }
    if (j['settings'] is Map) {
      settings.load(Map<String, dynamic>.from(j['settings'] as Map));
      await saveSettings();
    }
    await _loadAll();
    await _changed();
    return n;
  }

  String exportLogsCsv() {
    final b = StringBuffer(
        'tanggal,jam,surah_awal,ayat_awal,surah_akhir,ayat_akhir,juz_awal,juz_akhir,halaman,menit,ayat_baru,catatan\n');
    for (final l in activeLogs.reversed) {
      b.writeln([
        l.date,
        l.time,
        QuranMeta.surahNames[l.surahStart - 1],
        l.ayahStart,
        QuranMeta.surahNames[l.surahEnd - 1],
        l.ayahEnd,
        QuranMeta.juzOf(l.surahStart, l.ayahStart),
        QuranMeta.juzOf(l.surahEnd, l.ayahEnd),
        l.pages?.toStringAsFixed(1) ?? '',
        l.minutes ?? '',
        result.newAyatPerLog[l.id] ?? 0,
        '"${l.note.replaceAll('"', '""')}"',
      ].join(','));
    }
    return b.toString();
  }

  String exportNotesText() {
    final b = StringBuffer();
    for (final n in activeNotes) {
      b.writeln('## ${n.title}');
      if (n.surah != null) {
        b.writeln('QS ${QuranMeta.surahNames[n.surah! - 1]} : ${n.ayah ?? ''}');
      }
      b.writeln('[${TadabburNote.categories[n.category] ?? n.category}]');
      b.writeln(n.body);
      b.writeln();
    }
    return b.toString();
  }

  String exportStatsCsv() {
    final b = StringBuffer('tanggal,juz_dibaca,juz_baru_khatam,halaman,menit,sesi\n');
    final keys = result.days.keys.toList()..sort();
    for (final k in keys) {
      final d = result.days[k]!;
      b.writeln('$k,${d.juz.toStringAsFixed(3)},${d.newJuz.toStringAsFixed(3)},'
          '${d.pages.toStringAsFixed(1)},${d.minutes},${d.sessions}');
    }
    return b.toString();
  }
}
