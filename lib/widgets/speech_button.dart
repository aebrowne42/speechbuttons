import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/button_model.dart';
import 'button_image.dart';

/// A tappable button that shows a picture and the text it speaks.
class SpeechButton extends StatefulWidget {
  const SpeechButton({
    super.key,
    required this.button,
    required this.onTap,
    this.isSpeaking = false,
    this.onEdit,
    this.onDelete,
  });

  final ButtonModel button;
  final VoidCallback onTap;
  final bool isSpeaking;

  /// Edit and delete controls are shown only when these are set.
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  State<SpeechButton> createState() => _SpeechButtonState();
}

class _SpeechButtonState extends State<SpeechButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    if (widget.isSpeaking) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(SpeechButton old) {
    super.didUpdateWidget(old);
    if (widget.isSpeaking && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.isSpeaking && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..animateTo(0, duration: const Duration(milliseconds: 150));
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: widget.button.text,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 100),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                if (_pulse.value > 0)
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.45),
                    blurRadius: 6 + 10 * _pulse.value,
                    spreadRadius: 1 + 3 * _pulse.value,
                  ),
              ],
            ),
            child: child,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Material(
                  color: widget.isSpeaking
                      ? colors.primaryContainer
                      : colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: widget.isSpeaking
                          ? colors.primary
                          : colors.outlineVariant,
                      width: widget.isSpeaking ? 3 : 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTapDown: (_) => setState(() => _pressed = true),
                    onTapCancel: () => setState(() => _pressed = false),
                    onTap: () {
                      setState(() => _pressed = false);
                      HapticFeedback.lightImpact();
                      widget.onTap();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: ButtonImage(
                                  imagePath: widget.button.imagePath),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.button.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.onEdit != null)
                Positioned(
                  top: 4,
                  left: 4,
                  child: CornerButton(
                    icon: Icons.edit,
                    tooltip: 'Edit "${widget.button.text}"',
                    color: colors.primary,
                    onPressed: widget.onEdit!,
                  ),
                ),
              if (widget.onDelete != null)
                Positioned(
                  top: 4,
                  right: 4,
                  child: CornerButton(
                    icon: Icons.close,
                    tooltip: 'Delete "${widget.button.text}"',
                    color: colors.error,
                    onPressed: widget.onDelete!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small round edit/delete control drawn on a card's corner.
class CornerButton extends StatelessWidget {
  const CornerButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: CircleBorder(side: BorderSide(color: color, width: 1.5)),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}
