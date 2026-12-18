import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:speechapp/models/button_model.dart';
import 'package:speechapp/models/page_model.dart';
import 'package:speechapp/services/backup_service.dart';
import 'package:speechapp/services/image_service.dart';

import 'helpers.dart';

void main() {
  late Directory tmp;

  setUp(() async => tmp = await Directory.systemTemp.createTemp('sb_backup'));
  tearDown(() async => tmp.delete(recursive: true));

  Uint8List bigPhoto() => img.encodePng(img.Image(width: 1600, height: 900));

  test('photos are shrunk to at most 1000px and saved as JPEG', () async {
    final images = ImageService(imagesDir: tmp);
    final path = await images.saveImageBytes(bigPhoto());
    expect(path, startsWith(ButtonModel.filePrefix));
    final saved = img.decodeJpg(await images.resolve(path)!.readAsBytes())!;
    expect(saved.width, 1000);
    expect(saved.height, closeTo(562, 1));
  });

  test('backup and restore round-trip pages, buttons, photos, settings',
      () async {
    // Device A: a page with a photo button and an icon button.
    final dirA = await Directory('${tmp.path}/a').create();
    final imagesA = ImageService(imagesDir: dirA);
    final dbA = memoryDb();
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    await dbA.insertPage(PageModel(
        id: 'p', name: 'Family', displayOrder: 5, createdAt: now, updatedAt: now));
    final photo = await imagesA.saveImageBytes(bigPhoto());
    await dbA.insertButton(ButtonModel(
        id: 'mum', text: 'Mum', imagePath: photo, gridPosition: 0,
        pageId: 'p', createdAt: now, updatedAt: now));
    await dbA.insertButton(ButtonModel(
        id: 'hi', text: 'Hello', imagePath: 'icon:Hello', gridPosition: 1,
        pageId: 'p', createdAt: now, updatedAt: now));
    await dbA.setSetting('tts_rate', '0.8');
    await dbA.setSetting('lock_pin', '9999');

    final bytes = await BackupService(db: dbA, images: imagesA).createBackup();

    // Device B: has its own content and PIN, which get replaced/kept.
    final dirB = await Directory('${tmp.path}/b').create();
    final imagesB = ImageService(imagesDir: dirB);
    final dbB = memoryDb(seed: true);
    final stale = await imagesB.saveImageBytes(bigPhoto());
    await dbB.setSetting('lock_pin', '1111');

    final result =
        await BackupService(db: dbB, images: imagesB).restore(bytes);
    // Device A also had its default "My Buttons" page.
    expect(result.pages, 2);
    expect(result.buttons, 2);

    final pages = await dbB.getAllPages();
    expect(pages.map((p) => p.name), ['My Buttons', 'Family']);
    final buttons = await dbB.getButtonsForPage('p');
    expect(buttons.map((b) => b.text), ['Mum', 'Hello']);
    final restoredPhoto = imagesB.resolve(buttons.first.imagePath)!;
    expect(restoredPhoto.path, startsWith(dirB.path));
    expect(restoredPhoto.existsSync(), isTrue);
    expect(imagesB.resolve(stale), isNull, reason: 'unused photo removed');

    final settings = await dbB.getAllSettings();
    expect(settings['tts_rate'], '0.8');
    expect(settings['lock_pin'], '1111', reason: 'PIN stays per device');
  });

  test('rejects files that are not backups, changing nothing', () async {
    final db = memoryDb(seed: true);
    final service =
        BackupService(db: db, images: ImageService(imagesDir: tmp));
    await expectLater(
      service.restore(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<Exception>().having(
          (e) => '$e', 'message', contains('not a Speech Buttons backup'))),
    );
    expect(await db.getAllPages(), hasLength(4));
  });
}
