import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/page_model.dart';
import '../services/database_service.dart';
import '../services/image_service.dart';
import '../utils/errors.dart';

class PageProvider extends ChangeNotifier {
  PageProvider({required this._db, required this._images});

  final DatabaseService _db;
  final ImageService _images;
  static const _uuid = Uuid();

  List<PageModel> _pages = [];
  Map<String, int> _buttonCounts = {};
  bool _isLoading = true;
  String? _error;

  List<PageModel> get pages => List.unmodifiable(_pages);
  bool get hasPages => _pages.isNotEmpty;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int buttonCount(String pageId) => _buttonCounts[pageId] ?? 0;

  Future<void> initialize() => loadPages();

  Future<void> loadPages() async {
    _isLoading = _pages.isEmpty;
    notifyListeners();
    try {
      _pages = await _db.getAllPages();
      _buttonCounts = await _db.getButtonCounts();
      _error = null;
    } catch (e) {
      debugPrint('PageProvider.loadPages error: $e');
      _error = errorMessage(e,
          fallback: 'Could not load pages. Please restart the app.');
    }
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<PageModel> addPage(String name) async {
    final now = DateTime.now();
    final page = PageModel(
      id: _uuid.v4(),
      name: name.trim(),
      displayOrder: _pages.isEmpty ? 0 : _pages.last.displayOrder + 1,
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertPage(page);
    _pages = [..._pages, page];
    notifyListeners();
    return page;
  }

  Future<void> updatePage(PageModel page) async {
    final updated = page.copyWith(updatedAt: DateTime.now());
    await _db.updatePage(updated);
    _pages = [for (final p in _pages) p.id == page.id ? updated : p];
    notifyListeners();
  }

  Future<void> deletePageWithButtons(PageModel page) async {
    final imagePaths = await _db.deletePageWithButtons(page.id);
    _pages = _pages.where((p) => p.id != page.id).toList();
    _buttonCounts.remove(page.id);
    notifyListeners();
    for (final path in imagePaths.toSet()) {
      if (await _db.countButtonsUsingImage(path) == 0) {
        await _images.delete(path);
      }
    }
  }

  /// Saves a new page order. On failure the old order comes back.
  Future<void> reorderPages(List<PageModel> newOrder) async {
    final previous = _pages;
    _pages = [
      for (var i = 0; i < newOrder.length; i++)
        newOrder[i].copyWith(displayOrder: i),
    ];
    notifyListeners();
    try {
      await _db.reorderPages(_pages);
    } catch (e) {
      _pages = previous;
      notifyListeners();
      rethrow;
    }
  }
}
