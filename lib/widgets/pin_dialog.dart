import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the caregiver PIN. Returns true if the right PIN was entered.
Future<bool> showCheckPinDialog(BuildContext context, String pin) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _PinDialog(
      title: 'Enter PIN',
      check: (value) => value == pin ? null : 'Wrong PIN',
    ),
  );
  return ok ?? false;
}

/// Asks for a new PIN twice. Returns the PIN, or null if cancelled.
Future<String?> showSetPinDialog(BuildContext context) async {
  final first = await showDialog<String>(
    context: context,
    builder: (_) => _PinDialog(
      title: 'Choose a PIN',
      message: '4 to 8 digits. You will need it to unlock editing.',
      check: (value) => value.length < 4 ? 'Use at least 4 digits' : null,
      returnValue: true,
    ),
  );
  if (first == null || !context.mounted) return null;
  final second = await showDialog<String>(
    context: context,
    builder: (_) => _PinDialog(
      title: 'Enter the PIN again',
      check: (value) => value == first ? null : "PINs don't match",
      returnValue: true,
    ),
  );
  return second;
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({
    required this.title,
    required this.check,
    this.message,
    this.returnValue = false,
  });

  final String title;
  final String? message;

  /// Returns an error message, or null if the value is accepted.
  final String? Function(String value) check;

  /// Pop with the entered value instead of `true`.
  final bool returnValue;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text;
    final error = widget.check(value);
    if (error != null) {
      setState(() => _error = error);
      _controller.clear();
      return;
    }
    Navigator.of(context).pop(widget.returnValue ? value : true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message != null) ...[
            Text(widget.message!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, letterSpacing: 12),
            decoration: InputDecoration(
              errorText: _error,
              counterText: '',
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}
