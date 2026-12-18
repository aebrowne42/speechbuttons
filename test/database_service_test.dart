import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:speechapp/models/button_model.dart';
import 'package:speechapp/models/page_model.dart';
import 'package:speechapp/services/database_service.dart';
import 'package:speechapp/utils/icon_library.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

void main() {
  final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);

  ButtonModel button(String id, String pageId, int pos, {String? image}) =>
      ButtonModel(
        id: id,
        text: 'Text $id',
        imagePath: image,
        gridPosition: pos,
        pageId: pageId,
        createdAt: now,
        updatedAt: now,
      );

  test('new database has one "My Buttons" page when not seeded', () async {
    final db = memoryDb();
    final pages = await db.getAllPages();
    expect(pages.map((p) => p.name), ['My Buttons']);
    expect(await db.getAllButtons(), isEmpty);
    await db.close();
  });

  test('new database is seeded with starter pages and every icon', () async {
    final db = memoryDb(seed: true);
    final pages = await db.getAllPages();
    expect(pages.map((p) => p.name),
        ['Common', 'Food', 'Activities', 'Feelings']);
    final buttons = await db.getAllButtons();
    expect(buttons, hasLength(IconLibrary.icons.length));
    final counts = await db.getButtonCounts();
    expect(counts[pages.first.id],
        IconLibrary.getIconCountByCategory(IconCategory.common));
    expect(buttons.every((b) => b.hasIcon), isTrue);
    await db.close();
  });

  test('upgrades a version 1 database, keeping its buttons', () async {
    sqfliteFfiInit();
    final factory = databaseFactoryFfiNoIsolate;
    final dir = await Directory.systemTemp.createTemp('sb_upgrade');
    final path = '${dir.path}/speechapp.db';

    // Version 1 layout: no pages, no page_id.
    final v1 = await factory.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('CREATE TABLE buttons (id TEXT PRIMARY KEY, '
                'text TEXT NOT NULL, image_path TEXT, grid_position INTEGER '
                'NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER '
                'NOT NULL)');
            await db.execute(
                'CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT)');
          },
        ));
    for (var i = 0; i < 3; i++) {
      await v1.insert('buttons', {
        'id': 'b$i',
        'text': 'Old $i',
        'image_path': null,
        'grid_position': i,
        'created_at': 1,
        'updated_at': 1,
      });
    }
    await v1.close();

    final db = DatabaseService(factory: factory, path: path);
    final pages = await db.getAllPages();
    expect(pages.single.name, 'My Buttons');
    final buttons = await db.getButtonsForPage(pages.single.id);
    expect(buttons.map((b) => b.text), ['Old 0', 'Old 1', 'Old 2']);
    await db.close();
    await dir.delete(recursive: true);
  });

  test('pages and buttons: add, update, reorder, delete', () async {
    final db = memoryDb();
    final page = PageModel(
        id: 'p1', name: 'Food', displayOrder: 1, createdAt: now, updatedAt: now);
    await db.insertPage(page);
    await db.insertButton(button('a', 'p1', 0, image: 'file:/x/a.jpg'));
    await db.insertButton(button('b', 'p1', 1));
    await db.insertButton(button('c', 'p1', 2, image: 'file:/x/a.jpg'));

    await db.updatePage(page.copyWith(name: 'Snacks'));
    expect((await db.getAllPages()).last.name, 'Snacks');

    final buttons = await db.getButtonsForPage('p1');
    await db.reorderButtons(buttons.reversed.toList());
    expect((await db.getButtonsForPage('p1')).map((b) => b.id),
        ['c', 'b', 'a']);

    expect(await db.countButtonsUsingImage('file:/x/a.jpg'), 2);
    await db.deleteButton('a');
    expect(await db.countButtonsUsingImage('file:/x/a.jpg'), 1);

    final freed = await db.deletePageWithButtons('p1');
    expect(freed, ['file:/x/a.jpg']);
    expect(await db.getButtonsForPage('p1'), isEmpty);
    expect((await db.getAllPages()).map((p) => p.id), isNot(contains('p1')));
    await db.close();
  });

  test('updating a missing button throws a readable error', () async {
    final db = memoryDb();
    await expectLater(
      db.updateButton(button('nope', 'p', 0)),
      throwsA(isA<Exception>().having(
          (e) => e.toString(), 'message', contains('Button not found'))),
    );
    await db.close();
  });

  test('settings: set, overwrite, delete', () async {
    final db = memoryDb();
    await db.setSetting('a', '1');
    await db.setSetting('a', '2');
    await db.setSetting('b', 'x');
    await db.setSetting('b', null);
    expect(await db.getAllSettings(), {'a': '2'});
    await db.close();
  });
}
