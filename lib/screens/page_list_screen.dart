import 'package:flutter_reorderable_grid_view/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/page_model.dart';
import '../providers/page_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/errors.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/lock_button.dart';
import '../widgets/sentence_bar.dart';
import '../widgets/speech_button.dart' show CornerButton;
import 'button_grid_screen.dart';
import 'page_editor_screen.dart';
import 'settings_screen.dart';

/// Home screen: the pages (categories) of buttons.
class PageListScreen extends StatefulWidget {
  const PageListScreen({super.key});

  @override
  State<PageListScreen> createState() => _PageListScreenState();
}

class _PageListScreenState extends State<PageListScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openPage(PageModel page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ButtonGridScreen(page: page)),
    );
    if (mounted) await context.read<PageProvider>().loadPages();
  }

  void _addPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PageEditorScreen()),
    );
  }

  void _editPage(PageModel page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PageEditorScreen(page: page)),
    );
  }

  Future<void> _deletePage(PageModel page) async {
    final provider = context.read<PageProvider>();
    final count = provider.buttonCount(page.id);
    final ok = await confirm(
      context,
      title: 'Delete page?',
      message: count == 0
          ? 'Are you sure you want to delete "${page.name}"?\n\n'
              'This action cannot be undone.'
          : 'This will permanently delete "${page.name}" and the $count '
              'button${count == 1 ? '' : 's'} in it.\n\n'
              'This action cannot be undone.',
      confirmLabel: count == 0 ? 'Delete Page' : 'Delete Page and All Buttons',
    );
    if (!ok || !mounted) return;
    try {
      await provider.deletePageWithButtons(page);
      if (mounted) showSnack(context, 'Deleted "${page.name}"');
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not delete page: ${errorMessage(e)}',
            error: true);
      }
    }
  }

  Future<void> _reorder(
      List<PageModel> Function(List<PageModel>) reorder) async {
    final provider = context.read<PageProvider>();
    try {
      await provider.reorderPages(reorder(provider.pages));
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not reorder pages: ${errorMessage(e)}',
            error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>().settings;
    final locked = settings.locked;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Speech Buttons'),
        actions: [
          if (!locked)
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: 'Settings',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen()),
              ),
            ),
          const LockButton(),
        ],
      ),
      body: Column(
        children: [
          if (settings.sentenceStripEnabled) const SentenceBar(),
          Expanded(child: _buildBody(locked)),
        ],
      ),
      floatingActionButton: locked
          ? null
          : FloatingActionButton.extended(
              heroTag: 'page-list-fab',
              onPressed: _addPage,
              icon: const Icon(Icons.add),
              label: const Text('Add Page'),
            ),
    );
  }

  Widget _buildBody(bool locked) {
    final provider = context.watch<PageProvider>();
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && !provider.hasPages) {
      return ErrorState(
        message: provider.error!,
        onRetry: () {
          provider.clearError();
          provider.loadPages();
        },
      );
    }
    if (!provider.hasPages) {
      return EmptyState(
        icon: Icons.folder_open,
        title: 'No Pages Yet',
        message: 'Create your first category to organize your speech buttons.',
        tips: const [
          (Icons.add_circle_outline, 'Tap the + button to create your first page'),
          (Icons.category_outlined, 'Pages help organize your buttons by category'),
          (Icons.touch_app_outlined, 'Tap any page to see its buttons'),
          (Icons.open_with, 'Long press and drag to rearrange pages'),
        ],
        actionLabel: locked ? null : 'Create Your First Page',
        onAction: locked ? null : _addPage,
      );
    }

    final pages = provider.pages;
    final children = [
      for (final page in pages)
        _PageCard(
          key: ValueKey(page.id),
          page: page,
          buttonCount: provider.buttonCount(page.id),
          onTap: () => _openPage(page),
          onEdit: locked ? null : () => _editPage(page),
          onDelete: locked ? null : () => _deletePage(page),
        ),
    ];
    return ReorderableBuilder<PageModel>(
      scrollController: _scroll,
      enableDraggable: !locked,
      onReorder: _reorder,
      children: children,
      builder: (children) => GridView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        children: children,
      ),
    );
  }
}

class _PageCard extends StatelessWidget {
  const _PageCard({
    super.key,
    required this.page,
    required this.buttonCount,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final PageModel page;
  final int buttonCount;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        Positioned.fill(
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: FittedBox(
                        child: Icon(Icons.folder, color: colors.primary),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      page.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '$buttonCount button${buttonCount == 1 ? '' : 's'}',
                      style: text.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onEdit != null)
          Positioned(
            top: 6,
            left: 6,
            child: CornerButton(
              icon: Icons.edit,
              tooltip: 'Edit "${page.name}"',
              color: colors.primary,
              onPressed: onEdit!,
            ),
          ),
        if (onDelete != null)
          Positioned(
            top: 6,
            right: 6,
            child: CornerButton(
              icon: Icons.close,
              tooltip: 'Delete "${page.name}"',
              color: colors.error,
              onPressed: onDelete!,
            ),
          ),
      ],
    );
  }
}
