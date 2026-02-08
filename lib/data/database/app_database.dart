import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppDatabase {
  static Database? _database;
  static const _dbName = 'perkify.db';
  static const _dbVersion = 6;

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
        isArchived INTEGER NOT NULL DEFAULT 0,
        direction INTEGER NOT NULL DEFAULT 0,
        deliveryStatus INTEGER NOT NULL DEFAULT 0,
        threadId TEXT,
        mediaUri TEXT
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

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        smsId INTEGER,
        amount REAL NOT NULL,
        merchant TEXT NOT NULL,
        category INTEGER NOT NULL DEFAULT 9,
        transactionType INTEGER NOT NULL DEFAULT 0,
        accountInfo TEXT,
        paymentMethod INTEGER NOT NULL DEFAULT 5,
        date INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        customCategoryId INTEGER,
        isRefund INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE custom_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        iconName TEXT NOT NULL DEFAULT 'category_rounded',
        colorValue INTEGER NOT NULL DEFAULT 0xFF90A4AE,
        displayType INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE category_overrides (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        merchant TEXT NOT NULL UNIQUE,
        categoryIndex INTEGER,
        customCategoryId INTEGER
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
      'CREATE INDEX idx_messages_sender ON messages(sender)',
    );
    await db.execute(
      'CREATE INDEX idx_messages_direction ON messages(direction)',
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
    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions(date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions(category)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_merchant ON transactions(merchant)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE deals ADD COLUMN qualityScore INTEGER NOT NULL DEFAULT 50',
      );
    }
    if (oldVersion < 3) {
      // Add messaging columns
      await db.execute(
        'ALTER TABLE messages ADD COLUMN direction INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE messages ADD COLUMN deliveryStatus INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE messages ADD COLUMN threadId TEXT',
      );
      await db.execute(
        'ALTER TABLE messages ADD COLUMN mediaUri TEXT',
      );

      // Create transactions table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          smsId INTEGER,
          amount REAL NOT NULL,
          merchant TEXT NOT NULL,
          category INTEGER NOT NULL DEFAULT 9,
          transactionType INTEGER NOT NULL DEFAULT 0,
          accountInfo TEXT,
          paymentMethod INTEGER NOT NULL DEFAULT 5,
          date INTEGER NOT NULL,
          createdAt INTEGER NOT NULL
        )
      ''');

      // Add indexes
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_messages_sender ON messages(sender)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_messages_direction ON messages(direction)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_date ON transactions(date DESC)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_category ON transactions(category)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_transactions_merchant ON transactions(merchant)',
      );
    }
    if (oldVersion < 4) {
      // Add custom category and refund columns to transactions
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN customCategoryId INTEGER',
      );
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN isRefund INTEGER NOT NULL DEFAULT 0',
      );

      // Create custom_categories table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS custom_categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          iconName TEXT NOT NULL DEFAULT 'category_rounded',
          colorValue INTEGER NOT NULL DEFAULT 0xFF90A4AE
        )
      ''');

      // Create category_overrides table (AI learning)
      await db.execute('''
        CREATE TABLE IF NOT EXISTS category_overrides (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          merchant TEXT NOT NULL UNIQUE,
          categoryIndex INTEGER,
          customCategoryId INTEGER
        )
      ''');
    }
    if (oldVersion < 5) {
      // v5: Added creditCardBill (11) and investmentWithdrawal (12) categories.
      // Existing transactions with category = 11 ('other' previously) need to be
      // remapped to 13 (new 'other' index).
      await db.execute(
        'UPDATE transactions SET category = 13 WHERE category = 11',
      );
    }
    if (oldVersion < 6) {
      await db.execute(
        'ALTER TABLE custom_categories ADD COLUMN displayType INTEGER NOT NULL DEFAULT 0',
      );
    }
  }
}

/// Global database provider.
final appDatabaseProvider = Provider<AppDatabase>((ref) => AppDatabase());
