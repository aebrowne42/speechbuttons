/// How big the speech buttons are drawn.
enum ButtonSize {
  small('Small', 120),
  medium('Medium', 170),
  large('Large', 240);

  const ButtonSize(this.label, this.maxExtent);
  final String label;

  /// Largest width of one button; the grid fits as many columns as it can.
  final double maxExtent;
}

/// User preferences, stored as key/value text in the `app_settings` table.
class AppSettings {
  const AppSettings({
    this.voiceName,
    this.voiceLocale,
    this.speechRate = defaultSpeechRate,
    this.pitch = defaultPitch,
    this.volume = 1.0,
    this.sentenceStripEnabled = true,
    this.speakOnTap = true,
    this.buttonSize = ButtonSize.medium,
    this.locked = false,
    this.pin,
  });

  static const defaultSpeechRate = 0.45;
  static const defaultPitch = 1.0;

  /// Chosen text-to-speech voice; null uses the device default.
  final String? voiceName;
  final String? voiceLocale;

  /// 0.1 (slow) to 1.0 (fast), as understood by flutter_tts.
  final double speechRate;

  /// 0.5 (low) to 2.0 (high).
  final double pitch;
  final double volume;

  /// Show the sentence strip that collects tapped buttons.
  final bool sentenceStripEnabled;

  /// Speak each button as soon as it is tapped. When off (and the sentence
  /// strip is on) buttons only add words, which are spoken together.
  final bool speakOnTap;

  final ButtonSize buttonSize;

  /// Caregiver lock: hides editing so the board can't be changed by accident.
  final bool locked;

  /// Optional PIN asked for when unlocking.
  final String? pin;

  bool get hasPin => pin != null && pin!.isNotEmpty;

  static const _kVoiceName = 'tts_voice_name';
  static const _kVoiceLocale = 'tts_voice_locale';
  static const _kRate = 'tts_rate';
  static const _kPitch = 'tts_pitch';
  static const _kVolume = 'tts_volume';
  static const _kStrip = 'sentence_strip_enabled';
  static const _kSpeakOnTap = 'speak_on_tap';
  static const _kButtonSize = 'button_size';
  static const _kLocked = 'locked';
  static const _kPin = 'lock_pin';

  /// Settings that are left out of backups, so restoring a backup never
  /// locks someone out of a device.
  static const deviceOnlyKeys = {_kLocked, _kPin};

  factory AppSettings.fromMap(Map<String, String> m) {
    double num(String key, double fallback, double min, double max) =>
        (double.tryParse(m[key] ?? '') ?? fallback).clamp(min, max);
    return AppSettings(
      voiceName: m[_kVoiceName],
      voiceLocale: m[_kVoiceLocale],
      speechRate: num(_kRate, defaultSpeechRate, 0.1, 1.0),
      pitch: num(_kPitch, defaultPitch, 0.5, 2.0),
      volume: num(_kVolume, 1.0, 0.0, 1.0),
      sentenceStripEnabled: m[_kStrip] != 'false',
      speakOnTap: m[_kSpeakOnTap] != 'false',
      buttonSize: ButtonSize.values.firstWhere(
        (s) => s.name == m[_kButtonSize],
        orElse: () => ButtonSize.medium,
      ),
      locked: m[_kLocked] == 'true',
      pin: m[_kPin],
    );
  }

  /// All values as text; a null value means "delete this key".
  Map<String, String?> toMap() => {
        _kVoiceName: voiceName,
        _kVoiceLocale: voiceLocale,
        _kRate: speechRate.toString(),
        _kPitch: pitch.toString(),
        _kVolume: volume.toString(),
        _kStrip: sentenceStripEnabled.toString(),
        _kSpeakOnTap: speakOnTap.toString(),
        _kButtonSize: buttonSize.name,
        _kLocked: locked.toString(),
        _kPin: pin,
      };

  AppSettings copyWith({
    String? voiceName,
    String? voiceLocale,
    bool clearVoice = false,
    double? speechRate,
    double? pitch,
    double? volume,
    bool? sentenceStripEnabled,
    bool? speakOnTap,
    ButtonSize? buttonSize,
    bool? locked,
    String? pin,
    bool clearPin = false,
  }) {
    return AppSettings(
      voiceName: clearVoice ? null : (voiceName ?? this.voiceName),
      voiceLocale: clearVoice ? null : (voiceLocale ?? this.voiceLocale),
      speechRate: speechRate ?? this.speechRate,
      pitch: pitch ?? this.pitch,
      volume: volume ?? this.volume,
      sentenceStripEnabled: sentenceStripEnabled ?? this.sentenceStripEnabled,
      speakOnTap: speakOnTap ?? this.speakOnTap,
      buttonSize: buttonSize ?? this.buttonSize,
      locked: locked ?? this.locked,
      pin: clearPin ? null : (pin ?? this.pin),
    );
  }
}
