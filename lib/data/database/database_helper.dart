import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'database_migrations.dart';

class DatabaseHelper {
  static const String _dbName = 'dukko.db';
  static const int databaseVersion = DatabaseMigrations.currentVersion;

  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _database;
  Future<Database>? _databaseOpening;

  DatabaseHelper._internal();

  @visibleForTesting
  DatabaseHelper.forTesting(Database database) : _database = database;

  Future<Database> get database async {
    final Database? openDatabase = _database;
    if (openDatabase != null) return openDatabase;

    final Future<Database> opening =
        _databaseOpening ??= _initializeDatabase();
    try {
      final Database database = await opening;
      _database = database;
      return database;
    } catch (_) {
      _databaseOpening = null;
      rethrow;
    }
  }

  Future<T> transaction<T>(
    Future<T> Function(Transaction transaction) action, {
    bool? exclusive,
  }) async {
    final Database database = await this.database;
    return database.transaction<T>(action, exclusive: exclusive);
  }

  Future<File> get databaseFile async {
    final Database database = await this.database;
    return File(database.path);
  }

  Future<void> replaceDatabaseFrom(File source) async {
    final File target = await databaseFile;
    if (source.absolute.path.toLowerCase() ==
        target.absolute.path.toLowerCase()) {
      throw ArgumentError('The selected file is already the active database.');
    }

    final File staged = File('${target.path}.restore');
    final File previous = File('${target.path}.previous');
    if (await staged.exists()) await staged.delete();
    await source.copy(staged.path);
    await close();

    try {
      if (await previous.exists()) await previous.delete();
      if (await target.exists()) await target.rename(previous.path);
      await staged.rename(target.path);
      await database;
      if (await previous.exists()) await previous.delete();
    } catch (_) {
      if (await target.exists()) await target.delete();
      if (await previous.exists()) await previous.rename(target.path);
      _database = null;
      _databaseOpening = null;
      rethrow;
    } finally {
      if (await staged.exists()) await staged.delete();
    }
  }

  Future<Database> _initializeDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final databasePath = join(documentsDirectory.path, _dbName);

    return openDatabase(
      databasePath,
      version: databaseVersion,
      onConfigure: (Database database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: DatabaseMigrations.onCreate,
      onUpgrade: DatabaseMigrations.onUpgrade,
    );
  }

  Future<void> close() async {
    final Future<Database>? opening = _databaseOpening;
    if (opening != null) {
      await opening;
    }

    final Database? database = _database;
    if (database != null) {
      await database.close();
      _database = null;
      _databaseOpening = null;
    }
  }
}
