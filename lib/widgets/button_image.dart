import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/button_model.dart';
import '../services/image_service.dart';
import '../utils/icon_library.dart';

/// The picture on a button: a built-in icon, a photo, or a placeholder.
class ButtonImage extends StatelessWidget {
  const ButtonImage({super.key, required this.imagePath, this.iconSize});

  final String? imagePath;

  /// Size for icons; photos fill the available space.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final path = imagePath;
    if (path != null && path.startsWith(ButtonModel.iconPrefix)) {
      final entry = IconLibrary.getIconByName(
          path.substring(ButtonModel.iconPrefix.length));
      if (entry != null) {
        return BuiltInImage(entry: entry, iconSize: iconSize);
      }
    }
    final file = context.read<ImageService>().resolve(path);
    if (file != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          file,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: 600,
          errorBuilder: (_, _, _) => _placeholder(colors),
        ),
      );
    }
    return _placeholder(colors);
  }

  Widget _placeholder(ColorScheme colors) => LayoutBuilder(
        builder: (context, c) => Icon(
          Icons.chat_bubble_outline,
          size: iconSize ?? (c.biggest.shortestSide * 0.6).clamp(16, 120),
          color: colors.outline,
        ),
      );
}

/// A built-in picture: its bundled photo if it has one, otherwise its icon.
class BuiltInImage extends StatelessWidget {
  const BuiltInImage({super.key, required this.entry, this.iconSize});

  final IconEntry entry;

  /// Size for the icon; a photo fills the available space.
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final icon = LayoutBuilder(
      builder: (context, c) => Icon(
        entry.icon,
        size: iconSize ?? (c.biggest.shortestSide * 0.75).clamp(16, 160),
        color: Theme.of(context).colorScheme.primary,
      ),
    );
    final photo = entry.photo;
    if (photo == null) return icon;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(
        photo,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => icon,
      ),
    );
  }
}
