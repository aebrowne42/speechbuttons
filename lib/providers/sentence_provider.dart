import 'package:flutter/foundation.dart';

/// One word or phrase in the sentence strip.
@immutable
class SentenceWord {
  const SentenceWord({required this.text, this.imagePath});
  final String text;
  final String? imagePath;
}

/// The sentence built up by tapping buttons. It stays while moving between
/// pages, so a sentence can use words from several pages.
class SentenceProvider extends ChangeNotifier {
  static const maxWords = 40;

  final List<SentenceWord> _words = [];

  List<SentenceWord> get words => List.unmodifiable(_words);
  bool get isEmpty => _words.isEmpty;
  String get text => _words.map((w) => w.text).join(' ');

  void add(SentenceWord word) {
    if (_words.length >= maxWords) _words.removeAt(0);
    _words.add(word);
    notifyListeners();
  }

  void removeLast() {
    if (_words.isEmpty) return;
    _words.removeLast();
    notifyListeners();
  }

  void removeAt(int index) {
    _words.removeAt(index);
    notifyListeners();
  }

  void clear() {
    if (_words.isEmpty) return;
    _words.clear();
    notifyListeners();
  }
}
