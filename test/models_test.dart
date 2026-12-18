import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:speechapp/models/app_settings.dart';
import 'package:speechapp/models/button_model.dart';
import 'package:speechapp/screens/button_creator_screen.dart';
import 'package:speechapp/screens/page_editor_screen.dart';
import 'package:speechapp/utils/icon_library.dart';
import 'package:speechapp/utils/photo_credits.dart';

void main() {
  test('button round-trips through its database row', () {
    final b = ButtonModel(
      id: '1',
      text: 'Hello',
      imagePath: 'icon:Hello',
      gridPosition: 3,
      pageId: 'p',
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(2000),
    );
    expect(ButtonModel.fromDbMap(b.toDbMap()), b);
    expect(b.hasIcon, isTrue);
    expect(b.copyWith(clearImage: true).imagePath, isNull);
  });

  test('settings round-trip and tolerate bad values', () {
    const s = AppSettings(
      voiceName: 'v',
      voiceLocale: 'en-GB',
      speechRate: 0.7,
      pitch: 1.3,
      sentenceStripEnabled: false,
      speakOnTap: false,
      buttonSize: ButtonSize.large,
      locked: true,
      pin: '1234',
    );
    final map = {
      for (final e in s.toMap().entries)
        if (e.value != null) e.key: e.value!,
    };
    final back = AppSettings.fromMap(map);
    expect(back.voiceName, 'v');
    expect(back.speechRate, 0.7);
    expect(back.buttonSize, ButtonSize.large);
    expect(back.locked, isTrue);
    expect(back.pin, '1234');
    expect(back.sentenceStripEnabled, isFalse);

    final defaults = AppSettings.fromMap({'tts_rate': 'abc', 'tts_pitch': '9'});
    expect(defaults.speechRate, AppSettings.defaultSpeechRate);
    expect(defaults.pitch, 2.0);
    expect(defaults.sentenceStripEnabled, isTrue);
  });

  test('icon library has the 79 recovered icons with unique names', () {
    expect(IconLibrary.icons, hasLength(79));
    expect(IconLibrary.icons.map((e) => e.name).toSet(), hasLength(79));
    expect(IconLibrary.getIconByName('Hello')?.category, IconCategory.common);
    expect(IconLibrary.search('feeling').length,
        IconLibrary.getIconCountByCategory(IconCategory.emotions));
    expect(IconLibrary.search('pizza', category: IconCategory.emotions),
        isEmpty);
  });

  test('every built-in photo is bundled and credited', () {
    final withPhotos = IconLibrary.icons.where((e) => e.photo != null);
    expect(withPhotos, isNotEmpty);
    for (final entry in withPhotos) {
      final photo = entry.photo!;
      expect(photo, startsWith('assets/food/'), reason: entry.name);
      expect(File(photo).existsSync(), isTrue, reason: '$photo is missing');
      expect(PhotoCredits.forAsset(photo), isNotNull,
          reason: '$photo has no credit');
    }
    // Every credit belongs to a photo that is actually used.
    final used = withPhotos.map((e) => e.photo).toSet();
    for (final c in PhotoCredits.all) {
      expect(used, contains(c.asset));
    }
    expect(PhotoCredits.licenseText, contains('Wikimedia Commons'));
  });

  test('button text validation', () {
    expect(ButtonCreatorScreen.validateText(''), isNotNull);
    expect(ButtonCreatorScreen.validateText('   '), isNotNull);
    expect(ButtonCreatorScreen.validateText('!!'), isNotNull);
    expect(ButtonCreatorScreen.validateText('I'), isNull);
    expect(ButtonCreatorScreen.validateText('¿Qué?'), isNull);
    expect(ButtonCreatorScreen.validateText('a' * 101), isNotNull);
  });

  test('page name validation', () {
    expect(PageEditorScreen.validateName(''), isNotNull);
    expect(PageEditorScreen.validateName('Food'), isNull);
    expect(PageEditorScreen.validateName('x' * 31), isNotNull);
  });
}
