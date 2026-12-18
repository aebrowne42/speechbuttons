import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/button_model.dart';
import '../providers/button_provider.dart';
import '../services/image_service.dart';
import '../services/tts_service.dart';
import '../utils/errors.dart';
import '../utils/snack.dart';
import '../widgets/icon_picker.dart';
import '../widgets/image_picker_helper.dart';
import '../widgets/speech_button.dart';

/// Creates a new button, or edits [button].
class ButtonCreatorScreen extends StatefulWidget {
  const ButtonCreatorScreen({super.key, this.button});

  final ButtonModel? button;

  static const maxLength = 100;

  /// Returns an error message, or null if [value] is valid button text.
  static String? validateText(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter some text for the button';
    if (text.length > maxLength) {
      return 'Text must be $maxLength characters or less';
    }
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text)) {
      return 'Text must contain at least one letter or number';
    }
    return null;
  }

  @override
  State<ButtonCreatorScreen> createState() => _ButtonCreatorScreenState();
}

class _ButtonCreatorScreenState extends State<ButtonCreatorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _text =
      TextEditingController(text: widget.button?.text ?? '');
  late String? _imagePath = widget.button?.imagePath;
  bool _saving = false;

  /// Photos taken on this screen that are not saved to a button yet.
  final _newPhotos = <String>{};

  bool get _isEditing => widget.button != null;

  bool get _hasChanges =>
      _text.text.trim() != (widget.button?.text ?? '') ||
      _imagePath != widget.button?.imagePath;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _chooseIcon() async {
    final entry = await showIconPickerDialog(context);
    if (entry == null) return;
    setState(() {
      _imagePath = '${ButtonModel.iconPrefix}${entry.name}';
      if (_text.text.trim().isEmpty) _text.text = entry.name;
    });
  }

  Future<void> _choosePhoto(ImageSource source) async {
    final path = await ImagePickerHelper.pick(context, source);
    if (path == null || !mounted) return;
    _newPhotos.add(path);
    setState(() => _imagePath = path);
  }

  /// Deletes photos taken here that did not end up on the button.
  void _discardUnusedPhotos({String? keep}) {
    final images = context.read<ImageService>();
    for (final path in _newPhotos) {
      if (path != keep) images.delete(path);
    }
    _newPhotos.clear();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final provider = context.read<ButtonProvider>();
    final text = _text.text.trim();
    try {
      if (_isEditing) {
        await provider.updateButton(widget.button!.copyWith(
          text: text,
          imagePath: _imagePath,
          clearImage: _imagePath == null,
        ));
      } else {
        await provider.addButton(text: text, imagePath: _imagePath);
      }
      if (!mounted) return;
      _discardUnusedPhotos(keep: _imagePath);
      showSnack(context, '${_isEditing ? 'Updated' : 'Created'} "$text"');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(
        context,
        '${_isEditing ? 'Could not update button' : 'Could not create button'}'
        ': ${errorMessage(e)}',
        error: true,
      );
    }
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your changes to this button will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final preview = ButtonModel(
      id: 'preview',
      text: _text.text.trim().isEmpty ? 'Preview' : _text.text.trim(),
      imagePath: _imagePath,
      gridPosition: 0,
      pageId: 'preview',
      createdAt: DateTime(2000),
      updatedAt: DateTime(2000),
    );

    return PopScope(
      canPop: !_hasChanges || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          if (!_saving) _discardUnusedPhotos();
          return;
        }
        if (await _confirmDiscard() && context.mounted) {
          _discardUnusedPhotos();
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Edit Button' : 'Create Button'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              Text('Button Text', style: text.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _text,
                maxLength: ButtonCreatorScreen.maxLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g., Hello, I need help, Thank you',
                  helperText: 'The words spoken when the button is tapped',
                  border: OutlineInputBorder(),
                ),
                validator: ButtonCreatorScreen.validateText,
              ),
              const SizedBox(height: 16),
              Text('Button Image', style: text.titleMedium),
              const SizedBox(height: 4),
              Text('Choose an icon or add a custom photo',
                  style: text.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _chooseIcon,
                    icon: const Icon(Icons.emoji_symbols),
                    label: const Text('Choose Icon'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _choosePhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Take Photo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _choosePhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('From Gallery'),
                  ),
                  if (_imagePath != null)
                    TextButton.icon(
                      onPressed: _saving
                          ? null
                          : () => setState(() => _imagePath = null),
                      icon: const Icon(Icons.hide_image_outlined),
                      label: const Text('Remove Image'),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Preview', style: text.titleMedium),
              const SizedBox(height: 4),
              Text('This is how your button will appear. Tap it to hear it.',
                  style: text.bodyMedium),
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  width: 180,
                  height: 180,
                  child: SpeechButton(
                    button: preview,
                    onTap: () {
                      context
                          .read<TtsService>()
                          .speak(preview.text)
                          .catchError((Object e) {
                        if (context.mounted) {
                          showSnack(context, errorMessage(e), error: true);
                        }
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'creator-fab',
          onPressed: _saving ? null : _save,
          tooltip: _isEditing ? 'Save changes' : 'Save and create button',
          icon: _saving
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text(_isEditing ? 'Update Button' : 'Save Button'),
        ),
      ),
    );
  }
}
