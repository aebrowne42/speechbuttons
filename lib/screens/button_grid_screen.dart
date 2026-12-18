import 'package:flutter_reorderable_grid_view/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/button_model.dart';
import '../models/page_model.dart';
import '../providers/button_provider.dart';
import '../providers/page_provider.dart';
import '../providers/sentence_provider.dart';
import '../providers/settings_provider.dart';
import '../services/tts_service.dart';
import '../utils/errors.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/lock_button.dart';
import '../widgets/sentence_bar.dart';
import '../widgets/speech_button.dart';
import 'button_creator_screen.dart';

/// The speech buttons on one page.
class ButtonGridScreen extends StatefulWidget {
  const ButtonGridScreen({super.key, required this.page});

  final PageModel page;

  @override
  State<ButtonGridScreen> createState() => _ButtonGridScreenState();
}

class _ButtonGridScreenState extends State<ButtonGridScreen> {
  final _scroll = ScrollController();

  /// Id of the button that was tapped last, highlighted while it speaks.
  String? _speakingId;

  @override
  void initState() {
    super.initState();
    // Load after the first frame: loading notifies listeners, which is not
    // allowed while this screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ButtonProvider>().setCurrentPage(widget.page.id);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The page's latest name, in case it was renamed.
  String get _pageName =>
      context
          .select<PageProvider, PageModel?>((p) =>
              p.pages.where((pg) => pg.id == widget.page.id).firstOrNull)
          ?.name ??
      widget.page.name;

  Future<void> _onButtonTap(ButtonModel button) async {
    final settings = context.read<SettingsProvider>().settings;
    if (settings.sentenceStripEnabled) {
      context.read<SentenceProvider>().add(
          SentenceWord(text: button.text, imagePath: button.imagePath));
    }
    if (settings.speakOnTap || !settings.sentenceStripEnabled) {
      setState(() => _speakingId = button.id);
      try {
        await context.read<TtsService>().speak(button.text);
      } catch (e) {
        if (mounted) {
          showSnack(context, 'Could not speak: ${errorMessage(e)}',
              error: true);
        }
      }
    }
  }

  void _addButton() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const ButtonCreatorScreen(),
    ));
  }

  void _editButton(ButtonModel button) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ButtonCreatorScreen(button: button),
    ));
  }

  Future<void> _deleteButton(ButtonModel button) async {
    final ok = await confirm(
      context,
      title: 'Delete button?',
      message: 'Are you sure you want to delete "${button.text}"?\n\n'
          'This action cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!ok || !mounted) return;
    try {
      await context.read<ButtonProvider>().deleteButton(button);
      if (mounted) showSnack(context, 'Deleted "${button.text}"');
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not delete button: ${errorMessage(e)}',
            error: true);
      }
    }
  }

  Future<void> _reorder(
      List<ButtonModel> Function(List<ButtonModel>) reorder) async {
    final provider = context.read<ButtonProvider>();
    try {
      await provider.reorderButtons(reorder(provider.buttons));
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not reorder buttons: ${errorMessage(e)}',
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
        title: Text(_pageName),
        actions: const [LockButton()],
      ),
      body: Column(
        children: [
          if (settings.sentenceStripEnabled) const SentenceBar(),
          Expanded(child: _buildBody(locked, settings.buttonSize.maxExtent)),
        ],
      ),
      floatingActionButton: locked
          ? null
          : FloatingActionButton.extended(
              heroTag: 'button-grid-fab',
              onPressed: _addButton,
              icon: const Icon(Icons.add),
              label: const Text('Add Button'),
            ),
    );
  }

  Widget _buildBody(bool locked, double maxExtent) {
    final provider = context.watch<ButtonProvider>();
    final speaking = context.select<TtsService, bool>((t) => t.isSpeaking);

    if (provider.currentPageId != widget.page.id || provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.buttons.isEmpty) {
      return ErrorState(
        message: provider.error!,
        onRetry: () {
          provider.clearError();
          provider.loadButtons();
        },
      );
    }
    if (provider.buttons.isEmpty) {
      return EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'No Buttons in "$_pageName"',
        message: 'Create buttons that speak for you with just a tap.',
        tips: const [
          (Icons.add_circle_outline, 'Tap the + button to create your first button'),
          (Icons.image_outlined, 'Add an icon or photo to make it personal'),
          (Icons.record_voice_over_outlined, 'Tap any button to speak its message'),
          (Icons.open_with, 'Long press and drag to rearrange'),
        ],
        actionLabel: locked ? null : 'Create Your First Button',
        onAction: locked ? null : _addButton,
      );
    }

    final children = [
      for (final button in provider.buttons)
        SpeechButton(
          key: ValueKey(button.id),
          button: button,
          isSpeaking: speaking && _speakingId == button.id,
          onTap: () => _onButtonTap(button),
          onEdit: locked ? null : () => _editButton(button),
          onDelete: locked ? null : () => _deleteButton(button),
        ),
    ];
    return ReorderableBuilder<ButtonModel>(
      scrollController: _scroll,
      enableDraggable: !locked,
      onReorder: _reorder,
      children: children,
      builder: (children) => GridView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(12, 12, 12, locked ? 12 : 96),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: maxExtent,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        children: children,
      ),
    );
  }
}
