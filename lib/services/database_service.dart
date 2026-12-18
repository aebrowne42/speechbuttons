import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/button_model.dart';
import '../models/page_model.dart';
import 'starter_content.dart';

/// SQLite storage for pages, buttons and settings.
///
/// The file name, table layout and version match the original app, so a
/// database created by version 1.0.0 opens unchanged.
class DatabaseService {
  DatabaseService({
    this._factory,
    this._path,
    this.seedStarterContent = true,
  });

  static final DatabaseService instance = DatabaseService();

  static const fileName = 'speechapp.db';
  static const version = 2;

  final DatabaseFactory? _factory;
  final String? _path;

  /// Whether a brand-new database is filled with the starter pages.
  final bool seedStarterContent;

  static const _uuid = Uuid();
  Future<Database>? _db;

  Future<Database> get database => _db ??= _open();

  Future<Database> _open() async {
    try {
      final factory = _factory ?? databaseFactory;
      final path = _path ?? p.join(await factory.getDatabasesPath(), fileName);
      return await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: version,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    } catch (e) {
      _db = null;
      debugPrint('DatabaseService: failed to open database: $e');
      throw Exception('Could not initialize storage. Please restart the app.');
    }
  }

  Future<void> close() async {
    final db = await _db;
    _db = null;
    await db?.close();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE pages (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        display_order INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE buttons (
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
        image_path TEXT,
        grid_position INTEGER NOT NULL,
        page_id TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    if (seedStarterContent) {
      await StarterContent.insertInto(db);
    } else {
      await _insertDefaultPage(db);
    }
  }

  /// Version 1 had no pages: every button lived on one screen. Move them all
  /// onto a "My Buttons" page.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS pages (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          display_order INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
      await db.execute('ALTER TABLE buttons ADD COLUMN page_id TEXT');
      final pageId = await _insertDefaultPage(db);
      await db.execute('UPDATE buttons SET page_id = ?', [pageId]);
    }
  }

  Future<String> _insertDefaultPage(DatabaseExecutor db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    await db.insert('pages', {
      'id': id,
      'name': 'My Buttons',
      'display_order': 0,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  // ---------------------------------------------------------------- pages

  Future<List<PageModel>> getAllPages() async {
    final db = await database;
    final rows = await db.query('pages', orderBy: 'display_order ASC');
    return rows.map(PageModel.fromDbMap).toList();
  }

  Future<void> insertPage(PageModel page) async {
    final db = await database;
    await db.insert('pages', page.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<void> updatePage(PageModel page) async {
    final db = await database;
    final count = await db.update('pages', page.toDbMap(),
        where: 'id = ?', whereArgs: [page.id]);
    if (count == 0) {
      throw Exception('Page not found. It may have been deleted.');
    }
  }

  /// Deletes a page and every button on it. Returns the image paths the
  /// deleted buttons used, so their photo files can be removed.
  Future<List<String>> deletePageWithButtons(String pageId) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query('buttons',
          columns: ['image_path'], where: 'page_id = ?', whereArgs: [pageId]);
      await txn.delete('buttons', where: 'page_id = ?', whereArgs: [pageId]);
      await txn.delete('pages', where: 'id = ?', whereArgs: [pageId]);
      return rows
          .map((r) => r['image_path'] as String?)
          .whereType<String>()
          .toList();
    });
  }

  /// Saves the order of [pages] (first in the list is shown first).
  Future<void> reorderPages(List<PageModel> pages) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < pages.length; i++) {
      batch.update('pages', {'display_order': i},
          where: 'id = ?', whereArgs: [pages[i].id]);
    }
    await batch.commit(noResult: true);
  }

  /// Number of buttons on each page, keyed by page id.
  Future<Map<String, int>> getButtonCounts() async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT page_id, COUNT(*) AS n FROM buttons GROUP BY page_id');
    return {
      for (final r in rows)
        if (r['page_id'] != null) r['page_id'] as String: r['n'] as int,
    };
  }

  // -------------------------------------------------------------- buttons

  Future<List<ButtonModel>> getButtonsForPage(String pageId) async {
    final db = await database;
    final rows = await db.query('buttons',
        where: 'page_id = ?',
        whereArgs: [pageId],
        orderBy: 'grid_position ASC');
    return rows.map(ButtonModel.fromDbMap).toList();
  }

  Future<List<ButtonModel>> getAllButtons() async {
    final db = await database;
    final rows = await db.query('buttons', orderBy: 'grid_position ASC');
    return rows.map(ButtonModel.fromDbMap).toList();
  }

  Future<void> insertButton(ButtonModel button) async {
    final db = await database;
    await db.insert('buttons', button.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<void> updateButton(ButtonModel button) async {
    final db = await database;
    final count = await db.update('buttons', button.toDbMap(),
        where: 'id = ?', whereArgs: [button.id]);
    if (count == 0) {
      throw Exception('Button not found. It may have been deleted.');
    }
  }

  Future<void> deleteButton(String id) async {
    final db = await database;
    await db.delete('buttons', where: 'id = ?', whereArgs: [id]);
  }

  /// Saves the order of [buttons] (first in the list is shown first).
  Future<void> reorderButtons(List<ButtonModel> buttons) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < buttons.length; i++) {
      batch.update('buttons', {'grid_position': i},
          where: 'id = ?', whereArgs: [buttons[i].id]);
    }
    await batch.commit(noResult: true);
  }

  /// How many buttons, on any page, use [imagePath].
  Future<int> countButtonsUsingImage(String imagePath) async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM buttons WHERE image_path = ?', [imagePath]);
    return rows.first['n'] as int;
  }

  // ------------------------------------------------------------- settings

  Future<Map<String, String>> getAllSettings() async {
    final db = await database;
    final rows = await db.query('app_settings');
    return {
      for (final r in rows)
        if (r['value'] != null) r['key'] as String: r['value'] as String,
    };
  }

  Future<void> setSetting(String key, String? value) async {
    final db = await database;
    if (value == null) {
      await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
    } else {
      await db.insert('app_settings', {'key': key, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // --------------------------------------------------------------- backup

  /// Replaces all pages, buttons and settings in one transaction.
  Future<void> replaceAll({
    required List<PageModel> pages,
    required List<ButtonModel> buttons,
    required Map<String, String> settings,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('buttons');
      await txn.delete('pages');
      await txn.delete('app_settings');
      final batch = txn.batch();
      for (final page in pages) {
        batch.insert('pages', page.toDbMap());
      }
      for (final button in buttons) {
        batch.insert('buttons', button.toDbMap());
      }
      settings.forEach((key, value) {
        batch.insert('app_settings', {'key': key, 'value': value});
      });
      await batch.commit(noResult: true);
    });
  }
}
