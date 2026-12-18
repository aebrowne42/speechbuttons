import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/page_model.dart';
import '../providers/page_provider.dart';
import '../utils/errors.dart';
import '../utils/snack.dart';

/// Creates a new page, or renames [page].
class PageEditorScreen extends StatefulWidget {
  const PageEditorScreen({super.key, this.page});

  final PageModel? page;

  static const maxLength = 30;

  /// Returns an error message, or null if [value] is a valid page name.
  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter a name for the page';
    if (name.length > maxLength) {
      return 'Name must be $maxLength characters or less';
    }
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(name)) {
      return 'Name must contain at least one letter or number';
    }
    return null;
  }

  @override
  State<PageEditorScreen> createState() => _PageEditorScreenState();
}

class _PageEditorScreenState extends State<PageEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.page?.name ?? '');
  bool _saving = false;

  bool get _isEditing => widget.page != null;
  bool get _hasChanges => _name.text.trim() != (widget.page?.name ?? '');

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final provider = context.read<PageProvider>();
    final name = _name.text.trim();
    try {
      if (_isEditing) {
        await provider.updatePage(widget.page!.copyWith(name: name));
      } else {
        await provider.addPage(name);
      }
      if (!mounted) return;
      showSnack(context, '${_isEditing ? 'Updated' : 'Created'} "$name"');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(
        context,
        '${_isEditing ? 'Could not update page' : 'Could not create page'}'
        ': ${errorMessage(e)}',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_hasChanges || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Discard changes?'),
            content: const Text('Your changes to this page will be lost.'),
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
        if ((discard ?? false) && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_isEditing ? 'Edit Page' : 'Create Page')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Page Name', style: text.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                autofocus: !_isEditing,
                maxLength: PageEditorScreen.maxLength,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'e.g., Home, Favorites, Common Phrases',
                  border: OutlineInputBorder(),
                ),
                validator: PageEditorScreen.validateName,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: colors.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Pages help you organize your speech buttons into '
                        'categories. For example: "Greetings", "Questions", '
                        'or "Emergency".',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'page-editor-fab',
          onPressed: _saving ? null : _save,
          tooltip: _isEditing ? 'Save changes' : 'Save and create page',
          icon: const Icon(Icons.check),
          label: Text(_isEditing ? 'Update Page' : 'Save Page'),
        ),
      ),
    );
  }
}
