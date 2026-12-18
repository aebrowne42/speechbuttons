import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../utils/icon_library.dart';

/// Pages and buttons a brand-new install starts with, built from the
/// built-in icons, so the app is useful the moment it is opened.
abstract final class StarterContent {
  static const _pageNames = {
    IconCategory.common: 'Common',
    IconCategory.food: 'Food',
    IconCategory.activities: 'Activities',
    IconCategory.emotions: 'Feelings',
  };

  static Future<void> insertInto(DatabaseExecutor db) async {
    const uuid = Uuid();
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    var order = 0;
    for (final category in IconCategory.values) {
      final pageId = uuid.v4();
      batch.insert('pages', {
        'id': pageId,
        'name': _pageNames[category]!,
        'display_order': order++,
        'created_at': now,
        'updated_at': now,
      });
      final icons = IconLibrary.getIconsByCategory(category);
      for (var i = 0; i < icons.length; i++) {
        batch.insert('buttons', {
          'id': uuid.v4(),
          'text': icons[i].name,
          'image_path': 'icon:${icons[i].name}',
          'grid_position': i,
          'page_id': pageId,
          'created_at': now,
          'updated_at': now,
        });
      }
    }
    await batch.commit(noResult: true);
  }
}
