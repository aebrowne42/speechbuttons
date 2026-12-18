import 'package:material_ui/material_ui.dart';

import '../utils/icon_library.dart';
import 'button_image.dart';

/// Opens the built-in icon picker. Returns the chosen icon, or null.
Future<IconEntry?> showIconPickerDialog(BuildContext context) {
  return showModalBottomSheet<IconEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => const FractionallySizedBox(
      heightFactor: 0.9,
      child: IconPickerWidget(),
    ),
  );
}

/// Search box, category tabs and a grid of the built-in icons.
class IconPickerWidget extends StatefulWidget {
  const IconPickerWidget({super.key});

  @override
  State<IconPickerWidget> createState() => _IconPickerWidgetState();
}

class _IconPickerWidgetState extends State<IconPickerWidget>
    with SingleTickerProviderStateMixin {
  /// null means "All".
  static const List<IconCategory?> _tabs = [null, ...IconCategory.values];

  late final TabController _tabController =
      TabController(length: _tabs.length, vsync: this)
        ..addListener(() => setState(() {}));
  final _search = TextEditingController();

  @override
  void dispose() {
    _tabController.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final category = _tabs[_tabController.index];
    final icons = IconLibrary.search(_search.text, category: category);
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search icons...',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            for (final c in _tabs)
              Tab(
                text: c == null
                    ? 'All • ${IconLibrary.icons.length}'
                    : '${c.label} • ${IconLibrary.getIconCountByCategory(c)}',
              ),
          ],
        ),
        Expanded(
          child: icons.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_off, size: 48, color: colors.outline),
                      const SizedBox(height: 8),
                      const Text('No icons found'),
                      Text(
                        _search.text.isNotEmpty
                            ? 'Try a different search term'
                            : 'No icons in this category',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 110,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: icons.length,
                  itemBuilder: (context, i) {
                    final entry = icons[i];
                    return Semantics(
                      button: true,
                      label: '${entry.name} icon. ${entry.description}',
                      excludeSemantics: true,
                      child: Card.outlined(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(entry),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox.square(
                                dimension: 56,
                                child: BuiltInImage(entry: entry, iconSize: 40),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
