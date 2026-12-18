import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import 'pin_dialog.dart';

/// App bar control for the caregiver lock.
///
/// Unlocked: one tap locks. Locked: hold for [holdDuration] to unlock (and
/// enter the PIN if one is set), so a child can't unlock it by tapping.
class LockButton extends StatefulWidget {
  const LockButton({super.key});

  static const holdDuration = Duration(seconds: 2);

  @override
  State<LockButton> createState() => _LockButtonState();
}

class _LockButtonState extends State<LockButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(vsync: this, duration: LockButton.holdDuration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _unlock();
        });

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _lock() async {
    await context.read<SettingsProvider>().setLocked(true);
    _showMessage('Editing locked. Press and hold the lock to unlock.');
  }

  Future<void> _unlock() async {
    _hold.reset();
    HapticFeedback.mediumImpact();
    final settings = context.read<SettingsProvider>();
    final pin = settings.settings.pin;
    if (settings.settings.hasPin &&
        !await showCheckPinDialog(context, pin!)) {
      return;
    }
    await settings.setLocked(false);
    if (mounted) _showMessage('Editing unlocked');
  }

  @override
  Widget build(BuildContext context) {
    final locked = context.select<SettingsProvider, bool>((s) => s.locked);
    if (!locked) {
      return IconButton(
        icon: const Icon(Icons.lock_open),
        tooltip: 'Lock editing',
        onPressed: _lock,
      );
    }
    return Semantics(
      button: true,
      label: 'Unlock editing. Press and hold.',
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _hold.forward(from: 0),
        onPointerUp: (_) {
          if (_hold.isAnimating) {
            _hold.reset();
            _showMessage('Press and hold the lock to unlock editing');
          }
        },
        onPointerCancel: (_) => _hold.reset(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _hold,
                  builder: (_, _) => CircularProgressIndicator(
                    value: _hold.value,
                    strokeWidth: 3,
                  ),
                ),
                const Icon(Icons.lock),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
