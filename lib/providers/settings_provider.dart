import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../services/database_service.dart';
import '../services/tts_service.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({required this._db, required this._tts});

  final DatabaseService _db;
  final TtsService _tts;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;
  bool get locked => _settings.locked;

  Future<void> load() async {
    try {
      _settings = AppSettings.fromMap(await _db.getAllSettings());
    } catch (e) {
      debugPrint('SettingsProvider.load error: $e');
    }
    notifyListeners();
    await _applyVoice();
  }

  Future<void> update(AppSettings next) async {
    final previous = _settings;
    _settings = next;
    notifyListeners();
    final oldMap = previous.toMap();
    for (final entry in next.toMap().entries) {
      if (oldMap[entry.key] != entry.value) {
        await _db.setSetting(entry.key, entry.value);
      }
    }
    if (previous.speechRate != next.speechRate ||
        previous.pitch != next.pitch ||
        previous.volume != next.volume ||
        previous.voiceName != next.voiceName ||
        previous.voiceLocale != next.voiceLocale) {
      await _applyVoice();
    }
  }

  Future<void> setLocked(bool locked) => update(_settings.copyWith(locked: locked));

  Future<void> _applyVoice() async {
    final s = _settings;
    await _tts.configure(
      rate: s.speechRate,
      pitch: s.pitch,
      volume: s.volume,
      voice: s.voiceName != null && s.voiceLocale != null
          ? TtsVoice(name: s.voiceName!, locale: s.voiceLocale!)
          : null,
    );
  }
}
