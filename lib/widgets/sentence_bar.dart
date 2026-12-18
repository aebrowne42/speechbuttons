import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/sentence_provider.dart';
import '../services/tts_service.dart';
import '../utils/errors.dart';
import 'button_image.dart';

/// The strip across the top that collects tapped words into a sentence.
class SentenceBar extends StatefulWidget {
  const SentenceBar({super.key});

  @override
  State<SentenceBar> createState() => _SentenceBarState();
}

class _SentenceBarState extends State<SentenceBar> {
  final _scroll = ScrollController();
  int _lastCount = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _speakAll(BuildContext context) async {
    final sentence = context.read<SentenceProvider>();
    if (sentence.isEmpty) return;
    try {
      await context.read<TtsService>().speak(sentence.text);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentence = context.watch<SentenceProvider>();
    final colors = Theme.of(context).colorScheme;
    final words = sentence.words;

    // Keep the newest word in view.
    if (words.length > _lastCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut);
        }
      });
    }
    _lastCount = words.length;

    return Material(
      color: colors.surfaceContainerHighest,
      child: SafeArea(
        top: false,
        bottom: false,
        child: SizedBox(
          height: 92,
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: words.isEmpty
                      ? 'Sentence strip, empty'
                      : 'Speak sentence: ${sentence.text}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => _speakAll(context),
                    child: words.isEmpty
                        ? Center(
                            child: Text(
                              'Tap buttons to build a sentence',
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                          )
                        : ListView.separated(
                            controller: _scroll,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            itemCount: words.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 6),
                            itemBuilder: (context, i) => _WordChip(
                              word: words[i],
                              onRemove: () => sentence.removeAt(i),
                            ),
                          ),
                  ),
                ),
              ),
              _BarAction(
                icon: Icons.backspace_outlined,
                tooltip: 'Remove last word',
                onPressed: words.isEmpty ? null : sentence.removeLast,
              ),
              _BarAction(
                icon: Icons.clear_all,
                tooltip: 'Clear sentence',
                onPressed: words.isEmpty ? null : sentence.clear,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed:
                        words.isEmpty ? null : () => _speakAll(context),
                    child: const Icon(Icons.volume_up, size: 34,
                        semanticLabel: 'Speak sentence'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.word, required this.onRemove});

  final SentenceWord word;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onLongPress: onRemove,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (word.imagePath != null)
              SizedBox(
                width: 40,
                height: 36,
                child: ButtonImage(imagePath: word.imagePath, iconSize: 30),
              ),
            Text(
              word.text,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarAction extends StatelessWidget {
  const _BarAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(icon),
        iconSize: 28,
        tooltip: tooltip,
        onPressed: onPressed,
      );
}
