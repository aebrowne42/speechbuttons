import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import '../models/app_settings.dart';
import '../models/button_model.dart';
import '../models/page_model.dart';
import 'database_service.dart';
import 'image_service.dart';

/// What a restore brought in.
class RestoreResult {
  const RestoreResult({required this.pages, required this.buttons});
  final int pages;
  final int buttons;
}

/// Saves everything (pages, buttons, photos, settings) to one `.zip` file,
/// and restores from one.
class BackupService {
  BackupService({required this.db, required this.images});

  final DatabaseService db;
  final ImageService images;

  static const format = 'speech-buttons-backup';
  static const formatVersion = 1;
  static const _manifest = 'backup.json';
  static const _imagesFolder = 'images';
  static final _safeName = RegExp(r'^[A-Za-z0-9._-]{1,128}$');

  String suggestedFileName([DateTime? now]) {
    final d = now ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'speech-buttons-backup-${d.year}-${two(d.month)}-${two(d.day)}.zip';
  }

  Future<Uint8List> createBackup() async {
    final pages = await db.getAllPages();
    final buttons = await db.getAllButtons();
    final settings = Map.of(await db.getAllSettings())
      ..removeWhere((k, _) => AppSettings.deviceOnlyKeys.contains(k));

    final archive = Archive();
    final added = <String>{};
    final buttonRows = <Map<String, Object?>>[];
    for (final b in buttons) {
      final row = b.toDbMap();
      final file = images.resolve(b.imagePath);
      if (b.hasPhoto) {
        if (file == null) {
          row['image_path'] = null; // photo is missing on this device
        } else {
          final name = p.basename(file.path);
          if (added.add(name)) {
            archive.add(ArchiveFile.bytes(
                '$_imagesFolder/$name', await file.readAsBytes()));
          }
          row['image_path'] = '${ButtonModel.filePrefix}$_imagesFolder/$name';
        }
      }
      buttonRows.add(row);
    }

    final manifest = {
      'format': format,
      'version': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'pages': pages.map((pg) => pg.toDbMap()).toList(),
      'buttons': buttonRows,
      'settings': settings,
    };
    archive.add(ArchiveFile.string(
        _manifest, const JsonEncoder.withIndent(' ').convert(manifest)));
    return ZipEncoder().encodeBytes(archive);
  }

  /// Replaces everything in the app with the contents of a backup.
  /// Throws an [Exception] with a readable message if the file is not a
  /// valid backup; in that case nothing is changed.
  Future<RestoreResult> restore(Uint8List bytes) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw Exception('This file is not a Speech Buttons backup.');
    }
    final manifestFile = archive.find(_manifest);
    if (manifestFile == null) {
      throw Exception('This file is not a Speech Buttons backup.');
    }

    final List<PageModel> pages;
    final List<ButtonModel> buttons;
    final Map<String, String> settings;
    try {
      final data =
          jsonDecode(utf8.decode(manifestFile.content)) as Map<String, dynamic>;
      if (data['format'] != format) {
        throw const FormatException('wrong format');
      }
      if ((data['version'] as int) > formatVersion) {
        throw Exception('This backup was made by a newer version of '
            'Speech Buttons. Please update the app first.');
      }
      pages = [
        for (final row in data['pages'] as List)
          PageModel.fromDbMap(Map<String, Object?>.from(row as Map)),
      ];
      final pageIds = pages.map((pg) => pg.id).toSet();
      buttons = [
        for (final row in data['buttons'] as List)
          ButtonModel.fromDbMap(Map<String, Object?>.from(row as Map)),
      ].where((b) => pageIds.contains(b.pageId)).toList();
      settings = {
        for (final e in (data['settings'] as Map? ?? {}).entries)
          if (!AppSettings.deviceOnlyKeys.contains(e.key))
            '${e.key}': '${e.value}',
      };
    } on FormatException {
      throw Exception('This backup file is damaged and cannot be restored.');
    } on TypeError {
      throw Exception('This backup file is damaged and cannot be restored.');
    }

    // Copy photos in, then point buttons at them.
    final restored = <ButtonModel>[];
    for (final b in buttons) {
      if (!b.hasPhoto) {
        restored.add(b);
        continue;
      }
      final stored = b.imagePath!.substring(ButtonModel.filePrefix.length);
      final name = p.basename(stored);
      final entry = archive.find('$_imagesFolder/$name');
      if (entry == null || !_safeName.hasMatch(name)) {
        restored.add(b.copyWith(clearImage: true));
        continue;
      }
      final path = await images.pathFor(name);
      await File(path.substring(ButtonModel.filePrefix.length))
          .writeAsBytes(entry.content, flush: true);
      restored.add(b.copyWith(imagePath: path));
    }

    // Keep this device's lock and PIN.
    final current = await db.getAllSettings();
    for (final key in AppSettings.deviceOnlyKeys) {
      final value = current[key];
      if (value != null) settings[key] = value;
    }

    await db.replaceAll(pages: pages, buttons: restored, settings: settings);
    await images.deleteUnused(
        restored.map((b) => b.imagePath).whereType<String>().toSet());
    return RestoreResult(pages: pages.length, buttons: restored.length);
  }
}
