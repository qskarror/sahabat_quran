import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Android / iOS (dan desktop jika diaktifkan dengan sqflite_common_ffi).
DatabaseFactory get appDbFactory => databaseFactory;

Future<String> appDbPath(String name) async =>
    p.join(await getDatabasesPath(), name);
