import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import 'db_factory.dart';

/// Penyimpanan lokal SQLite (offline-first).
/// Android/iOS: sqflite. Web: sqflite_common_ffi_web (SQLite WASM + IndexedDB).
class LocalDb {
  LocalDb._(this.db);
  final Database db;

  /// Tabel data pengguna (ikut backup & pemulihan).
  static const syncTables = [
    'reading_targets',
    'reading_logs',
    'bookmarks',
    'tadabbur_notes',
  ];

  static const _fontTable =
      'CREATE TABLE IF NOT EXISTS font_cache(page INTEGER PRIMARY KEY, data BLOB NOT NULL)';

  static Future<LocalDb> open() async {
    final path = await appDbPath('sahabat_khatam.db');
    final db = await appDbFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: (db, oldV, newV) async {
          if (oldV < 2) await db.execute(_fontTable);
        },
        onCreate: (db, v) async {
          await db.execute(_fontTable);
          final b = db.batch();
          b.execute('''CREATE TABLE reading_targets(
            id TEXT PRIMARY KEY, type TEXT NOT NULL, amount REAL NOT NULL,
            khatam_goal INTEGER NOT NULL, start_date TEXT NOT NULL,
            end_date TEXT, status TEXT NOT NULL, archived_at TEXT,
            purpose TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1)''');
          b.execute('''CREATE TABLE reading_logs(
            id TEXT PRIMARY KEY, date TEXT NOT NULL, time TEXT,
            surah_start INTEGER NOT NULL, ayah_start INTEGER NOT NULL,
            surah_end INTEGER NOT NULL, ayah_end INTEGER NOT NULL,
            pages REAL, minutes INTEGER, source TEXT, note TEXT,
            created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1)''');
          b.execute('CREATE INDEX idx_logs_date ON reading_logs(date)');
          b.execute('''CREATE TABLE bookmarks(
            id TEXT PRIMARY KEY, surah INTEGER NOT NULL, ayah INTEGER NOT NULL,
            label TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0, dirty INTEGER NOT NULL DEFAULT 1)''');
          b.execute('''CREATE TABLE tadabbur_notes(
            id TEXT PRIMARY KEY, surah INTEGER, ayah INTEGER, category TEXT,
            title TEXT, body TEXT, created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1)''');
          // Cache teks mushaf per surah (JSON mentah dari sumber), untuk offline.
          b.execute('''CREATE TABLE quran_cache(
            surah INTEGER PRIMARY KEY, source TEXT NOT NULL, json TEXT NOT NULL,
            fetched_at TEXT NOT NULL)''');
          b.execute('''CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT)''');
          await b.commit(noResult: true);
        },
      ),
    );
    return LocalDb._(db);
  }

  // ---------- generic syncable ----------
  Future<List<Map<String, dynamic>>> all(String table) =>
      db.query(table, orderBy: 'created_at');

  /// Simpan dari perubahan lokal (ditandai dirty untuk di-push).
  Future<void> upsertLocal(String table, Map<String, dynamic> row) =>
      db.insert(table, {...row, 'dirty': 1},
          conflictAlgorithm: ConflictAlgorithm.replace);

  /// Simpan dari backup: hanya jika lebih baru (berdasarkan updated_at).
  /// Upsert berbasis UUID → memulihkan berulang kali tidak menggandakan catatan.
  Future<bool> upsertRemote(String table, Map<String, dynamic> row) async {
    final existing = await db.query(table,
        columns: ['updated_at', 'dirty'],
        where: 'id = ?',
        whereArgs: [row['id']]);
    if (existing.isNotEmpty) {
      final localUpdated = existing.first['updated_at'] as String;
      if (localUpdated.compareTo(row['updated_at'] as String) >= 0) {
        return false;
      }
    }
    await db.insert(table, {...row, 'dirty': 0},
        conflictAlgorithm: ConflictAlgorithm.replace);
    return true;
  }

  Future<List<Map<String, dynamic>>> dirtyRows(String table) =>
      db.query(table, where: 'dirty = 1');

  Future<void> markClean(String table, String id, String updatedAt) =>
      db.update(table, {'dirty': 0},
          where: 'id = ? AND updated_at = ?', whereArgs: [id, updatedAt]);

  Future<void> markAllDirty() async {
    for (final t in syncTables) {
      await db.update(t, {'dirty': 1});
    }
  }

  Future<void> wipeUserData() async {
    for (final t in syncTables) {
      await db.delete(t);
    }
  }

  // ---------- kv ----------
  Future<String?> getKv(String k) async {
    final r = await db.query('kv', where: 'k = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  Future<void> setKv(String k, String? v) => db.insert('kv', {'k': k, 'v': v},
      conflictAlgorithm: ConflictAlgorithm.replace);

  // ---------- quran cache ----------
  Future<String?> cachedSurah(int surah) async {
    final r = await db.query('quran_cache',
        columns: ['json'], where: 'surah = ?', whereArgs: [surah]);
    return r.isEmpty ? null : r.first['json'] as String;
  }

  Future<void> cacheSurah(int surah, String source, String json) =>
      db.insert(
          'quran_cache',
          {
            'surah': surah,
            'source': source,
            'json': json,
            'fetched_at': DateTime.now().toUtc().toIso8601String()
          },
          conflictAlgorithm: ConflictAlgorithm.replace);

  Future<Set<int>> cachedSurahs() async {
    final r = await db.query('quran_cache', columns: ['surah']);
    return r.map((e) => (e['surah'] as num).toInt()).toSet();
  }

  // ---------- font halaman mushaf ----------
  Future<Uint8List?> cachedFont(int page) async {
    final r = await db.query('font_cache',
        columns: ['data'], where: 'page = ?', whereArgs: [page]);
    return r.isEmpty ? null : r.first['data'] as Uint8List;
  }

  Future<void> cacheFont(int page, Uint8List data) => db.insert(
      'font_cache', {'page': page, 'data': data},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<int> cachedFontCount() async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM font_cache')) ?? 0;
}
