import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

class DatabaseHelper {
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;

    final databaseDirectory = await getDatabasesPath();
    final databasePath = path.join(databaseDirectory, AppConstants.databaseName);
    final opened = await openDatabase(
      databasePath,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    _database = opened;
    return opened;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.visitsTable} (
        id TEXT PRIMARY KEY,
        shop_name TEXT NOT NULL,
        outcome TEXT NOT NULL,
        note TEXT,
        photo_path TEXT,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_visits_created_at ON ${AppConstants.visitsTable}(created_at)',
    );
    await db.execute(
      'CREATE INDEX idx_visits_sync_status ON ${AppConstants.visitsTable}(sync_status)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
