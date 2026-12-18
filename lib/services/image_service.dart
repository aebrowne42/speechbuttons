import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/button_model.dart';

/// Stores button photos in the app's private `button_images` folder.
class ImageService {
  ImageService({this._imagesDir});

  static final ImageService instance = ImageService();

  /// Photos are scaled down so their longest side is at most this.
  static const maxDimension = 1000;

  Directory? _imagesDir;
  static const _uuid = Uuid();

  Future<Directory> get imagesDir async {
    if (_imagesDir != null) return _imagesDir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'button_images'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return _imagesDir = dir;
  }

  /// Call once at startup so [resolve] can work synchronously.
  Future<void> initialize() async {
    await imagesDir;
  }

  /// Resizes, straightens and saves a photo, returning its `file:` path.
  Future<String> saveImageBytes(Uint8List bytes) async {
    final jpg = await Isolate.run(() => _prepare(bytes));
    if (jpg == null) {
      throw Exception('Could not read that picture. The file may be damaged '
          'or in an unsupported format.');
    }
    final dir = await imagesDir;
    final file = File(p.join(dir.path, '${_uuid.v4()}.jpg'));
    try {
      await file.writeAsBytes(jpg, flush: true);
    } on FileSystemException catch (e) {
      debugPrint('ImageService: could not write image: $e');
      final full = e.osError?.errorCode == 28; // ENOSPC
      throw Exception(full
          ? 'Storage is full. Please free up space and try again.'
          : 'Could not save image. Please try again.');
    }
    return '${ButtonModel.filePrefix}${file.path}';
  }

  static Uint8List? _prepare(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    var image = img.bakeOrientation(decoded);
    final longest =
        image.width > image.height ? image.width : image.height;
    if (longest > maxDimension) {
      image = image.width >= image.height
          ? img.copyResize(image,
              width: maxDimension, interpolation: img.Interpolation.average)
          : img.copyResize(image,
              height: maxDimension, interpolation: img.Interpolation.average);
    }
    return img.encodeJpg(image, quality: 85);
  }

  /// Finds the photo file for a `file:` image path.
  ///
  /// Falls back to the same file name in the images folder, which covers
  /// paths saved on another device or before the app folder moved.
  File? resolve(String? imagePath) {
    if (imagePath == null || !imagePath.startsWith(ButtonModel.filePrefix)) {
      return null;
    }
    final path = imagePath.substring(ButtonModel.filePrefix.length);
    final file = File(path);
    if (file.existsSync()) return file;
    final dir = _imagesDir;
    if (dir == null) return null;
    final local = File(p.join(dir.path, p.basename(path)));
    return local.existsSync() ? local : null;
  }

  /// `file:` path for a photo in the images folder called [fileName].
  Future<String> pathFor(String fileName) async =>
      '${ButtonModel.filePrefix}${p.join((await imagesDir).path, fileName)}';

  /// Deletes a photo, but only one inside the app's images folder.
  Future<void> delete(String? imagePath) async {
    final file = resolve(imagePath);
    if (file == null) return;
    final dir = await imagesDir;
    if (!p.isWithin(dir.path, file.path)) return;
    try {
      await file.delete();
    } catch (e) {
      debugPrint('ImageService: could not delete ${file.path}: $e');
    }
  }

  /// Deletes photos in the images folder that no button uses.
  Future<void> deleteUnused(Set<String> usedImagePaths) async {
    final dir = await imagesDir;
    final keep = usedImagePaths
        .map(resolve)
        .whereType<File>()
        .map((f) => p.normalize(f.path))
        .toSet();
    await for (final entity in dir.list()) {
      if (entity is File && !keep.contains(p.normalize(entity.path))) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }
}
