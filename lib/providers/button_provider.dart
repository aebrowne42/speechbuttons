import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/button_model.dart';
import '../services/database_service.dart';
import '../services/image_service.dart';
import '../utils/errors.dart';

/// The buttons on the page that is open.
class ButtonProvider extends ChangeNotifier {
  ButtonProvider({required this._db, required this._images});

  final DatabaseService _db;
  final ImageService _images;
  static const _uuid = Uuid();

  String? _pageId;
  List<ButtonModel> _buttons = [];
  bool _isLoading = false;
  String? _error;

  String? get currentPageId => _pageId;
  List<ButtonModel> get buttons => List.unmodifiable(_buttons);
  int get buttonCount => _buttons.length;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> setCurrentPage(String pageId) async {
    if (_pageId != pageId) {
      _pageId = pageId;
      _buttons = [];
    }
    await loadButtons();
  }

  Future<void> loadButtons() async {
    final pageId = _pageId;
    if (pageId == null) return;
    _isLoading = _buttons.isEmpty;
    notifyListeners();
    try {
      final buttons = await _db.getButtonsForPage(pageId);
      if (pageId != _pageId) return; // page changed while loading
      _buttons = buttons;
      _error = null;
    } catch (e) {
      debugPrint('ButtonProvider.loadButtons error: $e');
      _error = errorMessage(e,
          fallback: 'Could not load buttons. Please restart the app.');
    }
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<ButtonModel> addButton({
    required String text,
    String? imagePath,
  }) async {
    final pageId = _pageId;
    if (pageId == null) throw StateError('No page is open');
    final now = DateTime.now();
    final button = ButtonModel(
      id: _uuid.v4(),
      text: text.trim(),
      imagePath: imagePath,
      gridPosition: _buttons.isEmpty ? 0 : _buttons.last.gridPosition + 1,
      pageId: pageId,
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertButton(button);
    _buttons = [..._buttons, button];
    notifyListeners();
    return button;
  }

  Future<void> updateButton(ButtonModel button) async {
    final previous = _buttons.where((b) => b.id == button.id).firstOrNull;
    final updated = button.copyWith(updatedAt: DateTime.now());
    await _db.updateButton(updated);
    _buttons = [for (final b in _buttons) b.id == button.id ? updated : b];
    notifyListeners();
    if (previous != null && previous.imagePath != updated.imagePath) {
      await _deleteImageIfUnused(previous.imagePath);
    }
  }

  Future<void> deleteButton(ButtonModel button) async {
    await _db.deleteButton(button.id);
    _buttons = _buttons.where((b) => b.id != button.id).toList();
    notifyListeners();
    await _deleteImageIfUnused(button.imagePath);
  }

  /// Saves a new button order. On failure the old order comes back.
  Future<void> reorderButtons(List<ButtonModel> newOrder) async {
    final previous = _buttons;
    _buttons = [
      for (var i = 0; i < newOrder.length; i++)
        newOrder[i].copyWith(gridPosition: i),
    ];
    notifyListeners();
    try {
      await _db.reorderButtons(_buttons);
    } catch (e) {
      _buttons = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _deleteImageIfUnused(String? imagePath) async {
    if (imagePath == null || !imagePath.startsWith(ButtonModel.filePrefix)) {
      return;
    }
    if (await _db.countButtonsUsingImage(imagePath) == 0) {
      await _images.delete(imagePath);
    }
  }
}
