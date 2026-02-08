import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppDatabase {
  static Database? _database;
  static const _dbName = 'perkify.db';
  static const _dbVersion = 2;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sender TEXT NOT NULL,
        body TEXT NOT NULL,
        receivedAt INTEGER NOT NULL,
        isRead INTEGER NOT NULL DEFAULT 0,
        type INTEGER NOT NULL DEFAULT 0,
        dealId INTEGER,
        isArchived INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE deals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        smsId INTEGER,
        brand TEXT NOT NULL,
        couponCode TEXT,
        discountPercent REAL,
        discountAmount REAL,
        description TEXT,
        expiryDate INTEGER,
        category INTEGER NOT NULL DEFAULT 7,
        isUsed INTEGER NOT NULL DEFAULT 0,
        isExpired INTEGER NOT NULL DEFAULT 0,
        savedAmount REAL,
        qualityScore INTEGER NOT NULL DEFAULT 50,
        createdAt INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE savings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        dealId INTEGER NOT NULL,
        amount REAL NOT NULL,
        category INTEGER NOT NULL,
        brand TEXT NOT NULL,
        savedAt INTEGER NOT NULL
      )
    ''');

    // Indexes for common queries
    await db.execute(
      'CREATE INDEX idx_messages_type ON messages(type)',
    );
    await db.execute(
      'CREATE INDEX idx_messages_receivedAt ON messages(receivedAt DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_deals_category ON deals(category)',
    );
    await db.execute(
      'CREATE INDEX idx_deals_expiryDate ON deals(expiryDate)',
    );
    await db.execute(
      'CREATE INDEX idx_deals_isUsed ON deals(isUsed)',
    );
    await db.execute(
      'CREATE INDEX idx_savings_savedAt ON savings(savedAt DESC)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE deals ADD COLUMN qualityScore INTEGER NOT NULL DEFAULT 50',
      );
    }
  }
}

/// Global database provider.
final appDatabaseProvider = Provider<AppDatabase>((ref) => AppDatabase());
