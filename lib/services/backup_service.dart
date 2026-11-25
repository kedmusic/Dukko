import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../data/database/database_helper.dart';

class BackupService {
  BackupService({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  static const List<String> _requiredTables = [
    'categories',
    'products',
    'suppliers',
    'purchases',
    'purchase_items',
    'sales',
    'sale_items',
    'expenses',
    'stock_movements',
    'app_settings',
  ];

  final DatabaseHelper _databaseHelper;

  Future<Uri?> saveBackup() async {
    final File databaseFile = await _databaseHelper.databaseFile;
    final Database database = await _databaseHelper.database;
    await database.rawQuery('PRAGMA wal_checkpoint(FULL)');
    final String fileName = 'dukko_backup_${DateTime.now().millisecondsSinceEpoch}.db';
    return FilePicker.saveFile(
      dialogTitle: 'Save Dukko backup',
      fileName: fileName,
      bytes: await databaseFile.readAsBytes(),
    );
  }

  Future<void> shareBackup() async {
    final File databaseFile = await _databaseHelper.databaseFile;
    final Directory temporaryDirectory = await getTemporaryDirectory();
    final File shareFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}'
      'dukko_backup_${DateTime.now().millisecondsSinceEpoch}.db',
    );
    await databaseFile.copy(shareFile.path);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(shareFile.path)],
        subject: 'Dukko database backup',
      ),
    );
  }

  Future<File?> pickRestoreFile() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      dialogTitle: 'Select a Dukko backup',
      type: FileType.custom,
      allowedExtensions: const ['db', 'sqlite', 'sqlite3'],
    );
    if (files.isEmpty) return null;
    final String? path = files.first.path;
    if (path == null) {
      throw const FileSystemException('The selected backup could not be accessed.');
    }
    final File file = File(path);
    await validateBackup(file);
    return file;
  }

  Future<void> validateBackup(File file) async {
    if (!await file.exists() || await file.length() == 0) {
      throw const FormatException('The selected backup file is empty or missing.');
    }

    final Database candidate = await openDatabase(file.path, readOnly: true);
    try {
      final int version = await candidate.getVersion();
      if (version != DatabaseHelper.databaseVersion) {
        throw FormatException(
          'This backup uses database version $version; '
          'version ${DatabaseHelper.databaseVersion} is required.',
        );
      }

      final tableRows = await candidate.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final Set<String> tables =
          tableRows.map((row) => row['name'] as String).toSet();
      final List<String> missing =
          _requiredTables.where((table) => !tables.contains(table)).toList();
      if (missing.isNotEmpty) {
        throw FormatException(
          'The backup is missing required tables: ${missing.join(', ')}.',
        );
      }

      final integrityRows = await candidate.rawQuery('PRAGMA integrity_check');
      final String integrity =
          integrityRows.first.values.first?.toString() ?? '';
      if (integrity != 'ok') {
        throw const FormatException('The backup database is corrupt.');
      }
    } finally {
      await candidate.close();
    }
  }

  Future<void> restoreBackup(File file) async {
    await validateBackup(file);
    await _databaseHelper.replaceDatabaseFrom(file);
  }
}
