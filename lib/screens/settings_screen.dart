import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../providers/page_provider.dart';
import '../providers/sentence_provider.dart';
import '../providers/settings_provider.dart';
import '../services/backup_service.dart';
import '../services/tts_service.dart';
import '../utils/errors.dart';
import '../utils/snack.dart';
import '../widgets/pin_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Slider values while dragging; saved when the drag ends.
  double? _rate;
  double? _pitch;
  bool _busy = false;

  SettingsProvider get _provider => context.read<SettingsProvider>();

  Future<void> _update(AppSettings Function(AppSettings) change) =>
      _provider.update(change(_provider.settings));

  Future<void> _testVoice() async {
    try {
      await context.read<TtsService>().speak('Hello! This is how I sound.');
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    }
  }

  Future<void> _chooseVoice() async {
    final voices = await context.read<TtsService>().voices();
    if (!mounted) return;
    if (voices.isEmpty) {
      showSnack(context, 'No voices found. You can add voices in your '
          "device's text-to-speech settings.");
      return;
    }
    final current = _provider.settings;
    final chosen = await showDialog<TtsVoice?>(
      context: context,
      builder: (_) => _VoicePickerDialog(
        voices: voices,
        selectedName: current.voiceName,
        deviceLanguage:
            Localizations.localeOf(context).languageCode.toLowerCase(),
      ),
    );
    if (chosen == null) return; // dialog dismissed
    await _update((s) => chosen.name.isEmpty
        ? s.copyWith(clearVoice: true)
        : s.copyWith(voiceName: chosen.name, voiceLocale: chosen.locale));
    await _testVoice();
  }

  Future<void> _setPin() async {
    final pin = await showSetPinDialog(context);
    if (pin == null) return;
    await _update((s) => s.copyWith(pin: pin));
    if (mounted) showSnack(context, 'PIN saved');
  }

  Future<void> _removePin() async {
    final settings = _provider.settings;
    if (!await showCheckPinDialog(context, settings.pin!)) return;
    await _update((s) => s.copyWith(clearPin: true));
    if (mounted) showSnack(context, 'PIN removed');
  }

  Future<void> _lockNow() async {
    await _provider.setLocked(true);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _saveBackup() async {
    final backup = context.read<BackupService>();
    setState(() => _busy = true);
    try {
      final bytes = await backup.createBackup();
      final uri = await FilePicker.saveFile(
        fileName: backup.suggestedFileName(),
        bytes: bytes,
        mimeType: 'application/zip',
        dialogTitle: 'Save backup',
      );
      if (mounted && uri != null) showSnack(context, 'Backup saved');
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not save backup: ${errorMessage(e)}',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final ok = await confirm(
      context,
      title: 'Restore from backup?',
      message: 'Everything currently in the app (pages, buttons, photos and '
          'voice settings) will be replaced by the backup.',
      confirmLabel: 'Choose Backup File',
    );
    if (!ok || !mounted) return;
    final backup = context.read<BackupService>();
    final pages = context.read<PageProvider>();
    final sentence = context.read<SentenceProvider>();
    final settings = _provider;

    final file = await FilePicker.pickFile(
      dialogTitle: 'Choose a Speech Buttons backup',
      type: FileType.any,
    );
    if (file == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final result = await backup.restore(await file.xFile.readAsBytes());
      sentence.clear();
      await settings.load();
      await pages.loadPages();
      if (mounted) {
        showSnack(context,
            'Restored ${result.pages} pages and ${result.buttons} buttons');
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, errorMessage(e, fallback: 'Could not restore backup'),
            error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>().settings;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          children: [
            if (_busy) const LinearProgressIndicator(),
            const _Section('Voice'),
            ListTile(
              leading: const Icon(Icons.record_voice_over),
              title: const Text('Voice'),
              subtitle: Text(s.voiceName == null
                  ? 'Device default'
                  : '${s.voiceName} (${s.voiceLocale})'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _chooseVoice,
            ),
            _SliderTile(
              icon: Icons.speed,
              title: 'Speed',
              value: _rate ?? s.speechRate,
              min: 0.1,
              max: 1.0,
              label: _rateLabel(_rate ?? s.speechRate),
              onChanged: (v) => setState(() => _rate = v),
              onChangeEnd: (v) async {
                await _update((s) => s.copyWith(speechRate: v));
                if (mounted) setState(() => _rate = null);
              },
            ),
            _SliderTile(
              icon: Icons.graphic_eq,
              title: 'Pitch',
              value: _pitch ?? s.pitch,
              min: 0.5,
              max: 2.0,
              label: (_pitch ?? s.pitch).toStringAsFixed(1),
              onChanged: (v) => setState(() => _pitch = v),
              onChangeEnd: (v) async {
                await _update((s) => s.copyWith(pitch: v));
                if (mounted) setState(() => _pitch = null);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _testVoice,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Test Voice'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => _update((s) => s.copyWith(
                          speechRate: AppSettings.defaultSpeechRate,
                          pitch: AppSettings.defaultPitch,
                        )),
                    child: const Text('Reset Speed & Pitch'),
                  ),
                ],
              ),
            ),
            const _Section('Buttons'),
            SwitchListTile(
              secondary: const Icon(Icons.short_text),
              title: const Text('Sentence strip'),
              subtitle: const Text(
                  'Tapped buttons collect at the top so a whole sentence can '
                  'be spoken'),
              value: s.sentenceStripEnabled,
              onChanged: (v) =>
                  _update((s) => s.copyWith(sentenceStripEnabled: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up),
              title: const Text('Speak each button when tapped'),
              subtitle: const Text(
                  'Turn off to only speak when the sentence is played'),
              value: s.speakOnTap || !s.sentenceStripEnabled,
              onChanged: s.sentenceStripEnabled
                  ? (v) => _update((s) => s.copyWith(speakOnTap: v))
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.photo_size_select_large),
              title: const Text('Button size'),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SegmentedButton<ButtonSize>(
                  segments: [
                    for (final size in ButtonSize.values)
                      ButtonSegment(value: size, label: Text(size.label)),
                  ],
                  selected: {s.buttonSize},
                  onSelectionChanged: (v) =>
                      _update((s) => s.copyWith(buttonSize: v.first)),
                ),
              ),
            ),
            const _Section('Caregiver Lock'),
            ListTile(
              leading: const Icon(Icons.lock),
              title: const Text('Lock editing now'),
              subtitle: const Text(
                  'Hides add, edit, delete and settings so the board can\'t '
                  'be changed by accident. Press and hold the lock icon for '
                  '2 seconds to unlock.'),
              onTap: _lockNow,
            ),
            if (!s.hasPin)
              ListTile(
                leading: const Icon(Icons.pin),
                title: const Text('Set a PIN'),
                subtitle: const Text('Optional: ask for a PIN when unlocking'),
                onTap: _setPin,
              )
            else ...[
              ListTile(
                leading: const Icon(Icons.pin),
                title: const Text('Change PIN'),
                onTap: _setPin,
              ),
              ListTile(
                leading: Icon(Icons.no_encryption_outlined,
                    color: colors.error),
                title: const Text('Remove PIN'),
                onTap: _removePin,
              ),
            ],
            const _Section('Backup'),
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Save backup'),
              subtitle: const Text(
                  'Save all pages, buttons, photos and voice settings to a '
                  'file you can keep or move to another device'),
              onTap: _saveBackup,
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore from backup'),
              subtitle: const Text('Replace everything with a saved backup'),
              onTap: _restoreBackup,
            ),
            const _Section('About'),
            ListTile(
              leading: const Icon(Icons.favorite_outline),
              title: const Text('Speech Buttons'),
              subtitle: const Text(
                  'Free and open source AAC app. No ads, no accounts, and '
                  'nothing leaves this device unless you save a backup.'),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Speech Buttons',
                applicationLegalese: 'MIT License',
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  static String _rateLabel(double rate) {
    if (rate < 0.3) return 'Very slow';
    if (rate < 0.42) return 'Slow';
    if (rate < 0.58) return 'Normal';
    if (rate < 0.75) return 'Fast';
    return 'Very fast';
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
        ),
      );
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final IconData icon;
  final String title;
  final double value;
  final double min;
  final double max;
  final String label;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text('$title: $label'),
        subtitle: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: ((max - min) * 20).round(),
          label: label,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      );
}

/// Lists the device's voices, with the device language first.
/// Pops with the chosen voice; a voice with an empty name means "default".
class _VoicePickerDialog extends StatefulWidget {
  const _VoicePickerDialog({
    required this.voices,
    required this.selectedName,
    required this.deviceLanguage,
  });

  final List<TtsVoice> voices;
  final String? selectedName;
  final String deviceLanguage;

  @override
  State<_VoicePickerDialog> createState() => _VoicePickerDialogState();
}

class _VoicePickerDialogState extends State<_VoicePickerDialog> {
  late bool _allLanguages = !widget.voices.any(_isDeviceLanguage);

  bool _isDeviceLanguage(TtsVoice v) =>
      v.locale.toLowerCase().startsWith(widget.deviceLanguage);

  @override
  Widget build(BuildContext context) {
    final shown = _allLanguages
        ? widget.voices
        : widget.voices.where(_isDeviceLanguage).toList();
    return AlertDialog(
      title: const Text('Choose a voice'),
      contentPadding: const EdgeInsets.only(top: 12),
      content: SizedBox(
        width: 420,
        height: 480,
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Show all languages'),
              value: _allLanguages,
              onChanged: (v) => setState(() => _allLanguages = v),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  RadioGroup<String>(
                    groupValue: widget.selectedName ?? '',
                    onChanged: (_) {},
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Radio<String>(value: ''),
                          title: const Text('Device default'),
                          onTap: () => Navigator.of(context)
                              .pop(const TtsVoice(name: '', locale: '')),
                        ),
                        for (final v in shown)
                          ListTile(
                            leading: Radio<String>(value: v.name),
                            title: Text(v.name),
                            subtitle: Text(v.locale),
                            onTap: () => Navigator.of(context).pop(v),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
