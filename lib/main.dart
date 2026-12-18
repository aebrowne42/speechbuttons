import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/button_provider.dart';
import 'providers/page_provider.dart';
import 'providers/sentence_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/page_list_screen.dart';
import 'services/backup_service.dart';
import 'services/database_service.dart';
import 'services/image_service.dart';
import 'services/tts_service.dart';
import 'utils/photo_credits.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PhotoCredits.register();
  final db = DatabaseService.instance;
  final images = ImageService.instance;
  final tts = TtsService();
  await Future.wait([images.initialize(), tts.initialize()]);
  final settings = SettingsProvider(db: db, tts: tts);
  await settings.load();
  runApp(SpeechButtonsApp(
    db: db,
    images: images,
    tts: tts,
    settings: settings,
  ));
}

class SpeechButtonsApp extends StatelessWidget {
  const SpeechButtonsApp({
    super.key,
    required this.db,
    required this.images,
    required this.tts,
    required this.settings,
  });

  final DatabaseService db;
  final ImageService images;
  final TtsService tts;
  final SettingsProvider settings;

  static const seedColor = Colors.blue;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: db),
        Provider.value(value: images),
        Provider(create: (_) => BackupService(db: db, images: images)),
        ChangeNotifierProvider.value(value: tts),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => SentenceProvider()),
        ChangeNotifierProvider(
          create: (_) => PageProvider(db: db, images: images)..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => ButtonProvider(db: db, images: images),
        ),
      ],
      child: MaterialApp(
        title: 'Speech Buttons',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: const PageListScreen(),
      ),
    );
  }

  static ThemeData _theme(Brightness brightness) {
    final colors =
        ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness);
    return ThemeData(
      colorScheme: colors,
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
