import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speechapp/main.dart';
import 'package:speechapp/providers/settings_provider.dart';
import 'package:speechapp/services/image_service.dart';
import 'package:speechapp/services/tts_service.dart';

import 'helpers.dart';

void main() {
  late FakeTtsEngine engine;

  /// Lets real database work finish, then redraws.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> startApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    engine = FakeTtsEngine();
    final db = memoryDb(seed: true);
    final tts = TtsService(engine: engine);
    final settings = SettingsProvider(db: db, tts: tts);
    await tester.runAsync(() async {
      await tts.initialize();
      await settings.load();
    });
    final tmp = Directory.systemTemp.createTempSync('sb_app');
    await tester.pumpWidget(SpeechButtonsApp(
      db: db,
      images: ImageService(imagesDir: tmp),
      tts: tts,
      settings: settings,
    ));
    await settle(tester);
  }

  testWidgets('tapping a button speaks it and adds it to the sentence',
      (tester) async {
    await startApp(tester);
    expect(find.text('Common'), findsOneWidget);
    expect(find.text('Feelings'), findsOneWidget);
    expect(find.text('Tap buttons to build a sentence'), findsOneWidget);

    await tester.tap(find.text('Food'));
    await settle(tester);
    expect(find.text('Pizza'), findsOneWidget);
    // Foods show a real photo; words like "Hungry" keep their icon.
    expect(find.image(const AssetImage('assets/food/pizza.jpg')),
        findsOneWidget);
    expect(find.byIcon(Icons.local_pizza), findsNothing);
    expect(find.byIcon(Icons.restaurant), findsOneWidget);

    await tester.tap(find.text('Pizza'));
    await settle(tester);
    await tester.tap(find.text('Water'));
    await settle(tester);
    expect(engine.spoken, ['Pizza', 'Water']);
    expect(find.text('Tap buttons to build a sentence'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Speak sentence'));
    await settle(tester);
    expect(engine.spoken.last, 'Pizza Water');

    await tester.tap(find.byTooltip('Remove last word'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Speak sentence'));
    await settle(tester);
    expect(engine.spoken.last, 'Pizza');
  });

  testWidgets('locking hides editing controls', (tester) async {
    await startApp(tester);
    expect(find.text('Add Page'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);

    await tester.tap(find.byTooltip('Lock editing'));
    await settle(tester);
    expect(find.text('Add Page'), findsNothing);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.byTooltip('Delete "Food"'), findsNothing);

    // A quick tap does not unlock.
    await tester.tap(find.bySemanticsLabel('Unlock editing. Press and hold.'));
    await settle(tester);
    expect(find.text('Add Page'), findsNothing);

    // Holding for 2 seconds does.
    final gesture = await tester.startGesture(tester.getCenter(
        find.bySemanticsLabel('Unlock editing. Press and hold.')));
    await tester.pump(); // the hold animation starts its clock here
    await tester.pump(const Duration(milliseconds: 1000));
    await gesture.up(); // let go too early: still locked
    await settle(tester);
    expect(find.text('Add Page'), findsNothing);

    final hold = await tester.startGesture(tester.getCenter(
        find.bySemanticsLabel('Unlock editing. Press and hold.')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    await hold.up();
    await settle(tester);
    expect(find.text('Add Page'), findsOneWidget);
  });

  testWidgets('create a page and a button on it', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Add Page'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField), 'Family');
    await tester.tap(find.text('Save Page'));
    await settle(tester);
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('0 buttons'), findsOneWidget);

    await tester.tap(find.text('Family'));
    await settle(tester);
    expect(find.text('No Buttons in "Family"'), findsOneWidget);
    await tester.tap(find.text('Add Button'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField), 'Grandma');
    await tester.tap(find.text('Save Button'));
    await settle(tester);
    expect(find.text('Grandma'), findsOneWidget);

    await tester.pageBack();
    await settle(tester);
    expect(find.text('1 button'), findsOneWidget);
  });
}
