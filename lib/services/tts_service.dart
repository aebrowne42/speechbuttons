import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsState { uninitialized, ready, speaking, error }

/// A voice the device can speak with.
@immutable
class TtsVoice {
  const TtsVoice({required this.name, required this.locale});
  final String name;
  final String locale;

  @override
  bool operator ==(Object other) =>
      other is TtsVoice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

/// The parts of a text-to-speech engine the app uses. Tests supply a fake.
abstract class TtsEngine {
  Future<void> init({
    required VoidCallback onStart,
    required VoidCallback onDone,
    required void Function(String message) onError,
  });
  Future<bool> speak(String text);
  Future<void> stop();
  Future<void> configure({
    required double rate,
    required double pitch,
    required double volume,
    TtsVoice? voice,
  });
  Future<List<TtsVoice>> voices();
}

/// [TtsEngine] backed by the device's speech engine through flutter_tts.
class FlutterTtsEngine implements TtsEngine {
  final FlutterTts _tts = FlutterTts();

  @override
  Future<void> init({
    required VoidCallback onStart,
    required VoidCallback onDone,
    required void Function(String message) onError,
  }) async {
    _tts
      ..setStartHandler(onStart)
      ..setCompletionHandler(onDone)
      ..setCancelHandler(onDone)
      ..setErrorHandler((msg) => onError('$msg'));
    if (Platform.isIOS) {
      // Speak even when the ring/silent switch is set to silent.
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }
  }

  @override
  Future<bool> speak(String text) async => (await _tts.speak(text)) == 1;

  @override
  Future<void> stop() async => _tts.stop();

  @override
  Future<void> configure({
    required double rate,
    required double pitch,
    required double volume,
    TtsVoice? voice,
  }) async {
    await _tts.setSpeechRate(rate);
    await _tts.setPitch(pitch);
    await _tts.setVolume(volume);
    if (voice != null) {
      await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    } else {
      try {
        await _tts.clearVoice(); // back to the device default
      } catch (_) {
        // Not supported on every platform.
      }
    }
  }

  @override
  Future<List<TtsVoice>> voices() async {
    final raw = await _tts.getVoices;
    if (raw is! List) return const [];
    final voices = <TtsVoice>{};
    for (final v in raw) {
      if (v is Map && v['name'] != null && v['locale'] != null) {
        voices.add(TtsVoice(name: '${v['name']}', locale: '${v['locale']}'));
      }
    }
    final list = voices.toList()
      ..sort((a, b) => a.locale == b.locale
          ? a.name.compareTo(b.name)
          : a.locale.compareTo(b.locale));
    return list;
  }
}

/// Speaks text and reports whether speech is in progress.
class TtsService extends ChangeNotifier {
  TtsService({TtsEngine? engine}) : _engine = engine ?? FlutterTtsEngine();

  final TtsEngine _engine;
  TtsState _state = TtsState.uninitialized;
  String? _speakingText;

  TtsState get state => _state;
  bool get isSpeaking => _state == TtsState.speaking;

  /// The text currently being spoken, used to highlight its button.
  String? get speakingText => isSpeaking ? _speakingText : null;

  Future<void> initialize() async {
    if (_state != TtsState.uninitialized) return;
    try {
      await _engine.init(
        onStart: () => _setState(TtsState.speaking),
        onDone: () => _setState(TtsState.ready),
        onError: (msg) {
          debugPrint('TTS error: $msg');
          _setState(TtsState.ready);
        },
      );
      _setState(TtsState.ready);
    } catch (e) {
      debugPrint('Failed to initialize TTS: $e');
      _setState(TtsState.error);
    }
  }

  Future<void> configure({
    required double rate,
    required double pitch,
    required double volume,
    TtsVoice? voice,
  }) async {
    try {
      await _engine.configure(
          rate: rate, pitch: pitch, volume: volume, voice: voice);
    } catch (e) {
      debugPrint('Warning: failed to set TTS parameters: $e');
    }
  }

  Future<List<TtsVoice>> voices() async {
    try {
      return await _engine.voices();
    } catch (e) {
      debugPrint('Could not list voices: $e');
      return const [];
    }
  }

  /// Speaks [text], interrupting anything already being spoken.
  /// Throws an [Exception] with a message that can be shown to the user.
  Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (_state == TtsState.uninitialized) await initialize();
    if (_state == TtsState.error) {
      throw Exception('Text-to-speech is not available on this device. '
          'Please install or enable a text-to-speech engine in your '
          'device settings.');
    }
    if (isSpeaking) await stop();
    _speakingText = trimmed;
    _setState(TtsState.speaking);
    final ok = await _engine.speak(trimmed);
    if (!ok) {
      _setState(TtsState.ready);
      throw Exception('Could not speak. Please check your device settings.');
    }
  }

  Future<void> stop() async {
    try {
      await _engine.stop();
    } catch (e) {
      debugPrint('TtsService.stop failed: $e');
    }
    _setState(TtsState.ready);
  }

  void _setState(TtsState state) {
    if (_state == state) return;
    _state = state;
    notifyListeners();
  }
}
