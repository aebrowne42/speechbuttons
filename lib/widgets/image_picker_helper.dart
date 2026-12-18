import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/image_service.dart';
import '../utils/errors.dart';

/// Takes or picks a photo and saves it for use on a button.
abstract final class ImagePickerHelper {
  static final _picker = ImagePicker();

  /// Returns the saved photo's `file:` path, or null if cancelled or failed
  /// (failures are shown to the user).
  static Future<String?> pick(BuildContext context, ImageSource source) async {
    final images = context.read<ImageService>();
    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );
    } on PlatformException catch (e) {
      if (context.mounted) {
        final what = source == ImageSource.camera ? 'camera' : 'photo';
        _showError(
          context,
          e.code.contains('denied') || e.code.contains('access')
              ? 'Please allow $what access for Speech Buttons in your '
                  'device settings.'
              : 'Could not open the $what picker.',
        );
      }
      return null;
    }
    if (picked == null || !context.mounted) return null;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Saving image...'),
            ],
          ),
        ),
      ),
    );
    try {
      final bytes = await picked.readAsBytes();
      return await images.saveImageBytes(bytes);
    } catch (e) {
      if (context.mounted) {
        _showError(context, errorMessage(e, fallback: 'Could not save image'));
      }
      return null;
    } finally {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    }
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
  }
}
