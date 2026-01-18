import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/MonthlyBudget.dart';

class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'salary_tracker.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE monthly_budget(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            year INTEGER NOT NULL,
            month INTEGER NOT NULL,
            salary REAL NOT NULL,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            UNIQUE(year, month)
          );
        ''');

        await db.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            year INTEGER NOT NULL,
            month INTEGER NOT NULL,
            type TEXT NOT NULL, -- income|outcome
            description TEXT NOT NULL,
            amount REAL NOT NULL,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
          );
        ''');

        await db.execute('CREATE INDEX idx_txn_year_month ON transactions(year, month);');
        await db.execute('CREATE INDEX idx_txn_date ON transactions(date);');
      },
    );
  }

  // ===== Monthly salary =====
  Future<double?> getSalary(int year, int month) async {
    final database = await db;
    final rows = await database.query(
      'monthly_budget',
      where: 'year = ? AND month = ?',
      whereArgs: [year, month],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return (rows.first['salary'] as num).toDouble();
  }

  Future<void> upsertSalary(int year, int month, double salary) async {
    final database = await db;
    await database.insert(
      'monthly_budget',
      {'year': year, 'month': month, 'salary': salary},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ===== Transactions =====
  Future<int> insertTxn(Txn txn) async {
    final database = await db;
    return database.insert('transactions', txn.toMap());
  }

  Future<List<Txn>> listTxns(int year, int month) async {
    final database = await db;
    final rows = await database.query(
      'transactions',
      where: 'year = ? AND month = ?',
      whereArgs: [year, month],
      orderBy: 'date ASC, id ASC',
    );
    return rows.map((e) => Txn.fromMap(e)).toList();
  }

  Future<double> sumIncome(int year, int month) async {
    final database = await db;
    final rows = await database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE year=? AND month=? AND type="income"',
      [year, month],
    );
    return (rows.first['total'] as num).toDouble();
  }

  Future<double> sumOutcome(int year, int month) async {
    final database = await db;
    final rows = await database.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE year=? AND month=? AND type="outcome"',
      [year, month],
    );
    return (rows.first['total'] as num).toDouble();
  }

  // ✅ NEW: delete transaction by id
  Future<int> deleteTxn(int id) async {
    final database = await db;
    return database.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ✅ NEW: update transaction (edit)
  Future<int> updateTxn({
    required int id,
    required String description,
    required double amount,
    required String type, // income|outcome
    String? date, // optional
  }) async {
    final database = await db;

    final data = <String, Object?>{
      'description': description,
      'amount': amount,
      'type': type,
    };

    if (date != null) {
      data['date'] = date;
    }

    return database.update(
      'transactions',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

}
