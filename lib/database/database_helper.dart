import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/habit.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  Database? _database;
  Future<Database>? _databaseFuture;

  DatabaseHelper._init();

  Future<Database> get database {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return Future<Database>.value(existing);
    }

    final pending = _databaseFuture;
    if (pending != null) {
      return pending;
    }

    final future = _initDB('habit_tracker.db').then((db) {
      _database = db;
      return db;
    }).catchError((Object error, StackTrace stackTrace) {
      _databaseFuture = null;
      _database = null;
      Error.throwWithStackTrace(error, stackTrace);
    });

    _databaseFuture = future;
    return future;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        try {
          // WAL improves read/write concurrency on Android SQLite.
          await db.rawQuery('PRAGMA journal_mode = WAL');
        } catch (e) {
          debugPrint('Could not enable WAL mode: $e');
        }
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        daily_target INTEGER NOT NULL DEFAULT 1
          CHECK (daily_target >= 1),
        color TEXT NOT NULL DEFAULT '#1cb0f6',
        created_at TEXT NOT NULL,

        reminder_enabled INTEGER NOT NULL DEFAULT 0,
        reminder_type TEXT NOT NULL DEFAULT 'fixed',

        reminder_hour INTEGER NOT NULL DEFAULT 9,
        reminder_minute INTEGER NOT NULL DEFAULT 0,

        reminder_interval_minutes INTEGER NOT NULL DEFAULT 60,
        reminder_start_hour INTEGER NOT NULL DEFAULT 8,
        reminder_start_minute INTEGER NOT NULL DEFAULT 0,
        reminder_end_hour INTEGER NOT NULL DEFAULT 22,
        reminder_end_minute INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE completions (
        habit_id INTEGER NOT NULL,
        day TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 1
          CHECK (count >= 0),
        PRIMARY KEY (habit_id, day),
        FOREIGN KEY (habit_id)
          REFERENCES habits(id)
          ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _upgradeDB(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_enabled INTEGER NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_hour INTEGER NOT NULL DEFAULT 9
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_minute INTEGER NOT NULL DEFAULT 0
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_type TEXT NOT NULL DEFAULT 'fixed'
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_interval_minutes INTEGER NOT NULL DEFAULT 60
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_start_hour INTEGER NOT NULL DEFAULT 8
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_start_minute INTEGER NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_end_hour INTEGER NOT NULL DEFAULT 22
      ''');

      await db.execute('''
        ALTER TABLE habits
        ADD COLUMN reminder_end_minute INTEGER NOT NULL DEFAULT 0
      ''');
    }
  }

  Future<int> insertHabit(Habit habit) async {
    final db = await database;
    final values = habit.toMap();
    if (habit.id == null) {
      values.remove('id');
    }
    return db.insert('habits', values);
  }

  Future<List<Habit>> getHabits() async {
    final db = await database;

    final result = await db.query(
      'habits',
      orderBy: 'created_at DESC',
    );

    return result.map(Habit.fromMap).toList(growable: false);
  }

  Future<int> updateHabit(Habit habit) async {
    final db = await database;

    return db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<int> deleteHabit(int id) async {
    final db = await database;

    return db.delete(
      'habits',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> incrementCompletion(int habitId, String day) async {
    final db = await database;

    return db.transaction((txn) async {
      await txn.rawInsert(
        '''
        INSERT INTO completions (habit_id, day, count)
        VALUES (?, ?, 1)
        ON CONFLICT(habit_id, day)
        DO UPDATE SET count = count + 1
        ''',
        [habitId, day],
      );

      final result = await txn.query(
        'completions',
        columns: const ['count'],
        where: 'habit_id = ? AND day = ?',
        whereArgs: [habitId, day],
      );

      return result.first['count'] as int;
    });
  }

  Future<Map<String, int>> getCompletionHistory(int habitId) async {
    final db = await database;

    final result = await db.query(
      'completions',
      columns: const ['day', 'count'],
      where: 'habit_id = ?',
      whereArgs: [habitId],
    );

    return {
      for (final row in result) row['day'] as String: row['count'] as int,
    };
  }

  /// Fetches completion histories for all habits in a single SQLite query,
  /// avoiding N+1 queries and extra platform channel round-trips.
  Future<Map<int, Map<String, int>>> getAllCompletionHistories() async {
    final db = await database;

    final result = await db.query(
      'completions',
      columns: const ['habit_id', 'day', 'count'],
    );

    final histories = <int, Map<String, int>>{};
    for (final row in result) {
      final habitId = row['habit_id'] as int;
      final day = row['day'] as String;
      final count = row['count'] as int;
      (histories[habitId] ??= <String, int>{})[day] = count;
    }

    return histories;
  }

  Future<void> setCompletionCount(
    int habitId,
    String day,
    int count,
  ) async {
    final db = await database;

    if (count <= 0) {
      await db.delete(
        'completions',
        where: 'habit_id = ? AND day = ?',
        whereArgs: [habitId, day],
      );
      return;
    }

    await db.insert(
      'completions',
      {
        'habit_id': habitId,
        'day': day,
        'count': count,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Closes the cached database handle for clean test teardown.
  @visibleForTesting
  Future<void> closeForTest() async {
    final pending = _databaseFuture;
    var db = _database;
    _database = null;
    _databaseFuture = null;

    if (db == null && pending != null) {
      try {
        db = await pending;
      } catch (_) {
        // Ignore open failure during teardown.
      }
    }

    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
