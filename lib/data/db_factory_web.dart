import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web: SQLite WASM yang disimpan di IndexedDB.
/// Jalankan sekali: dart run sqflite_common_ffi_web:setup
DatabaseFactory get appDbFactory => databaseFactoryFfiWeb;

Future<String> appDbPath(String name) async => name;
