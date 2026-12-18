import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:speechapp/services/database_service.dart';
import 'package:speechapp/services/tts_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

var _dbCount = 0;

/// A fresh, empty database in a temporary file.
DatabaseService memoryDb({bool seed = false}) {
  sqfliteFfiInit();
  final dir = Directory.systemTemp.createTempSync('sb_db');
  return DatabaseService(
    factory: databaseFactoryFfiNoIsolate,
    path: '${dir.path}/test${_dbCount++}.db',
    seedStarterContent: seed,
  );
}

/// Records what would have been spoken.
class FakeTtsEngine implements TtsEngine {
  final spoken = <String>[];
  VoidCallback? _onDone;
  ({double rate, double pitch, double volume, TtsVoice? voice})? config;

  @override
  Future<void> init({
    required VoidCallback onStart,
    required VoidCallback onDone,
    required void Function(String message) onError,
  }) async {
    _onDone = onDone;
  }

  @override
  Future<bool> speak(String text) async {
    spoken.add(text);
    _onDone?.call();
    return true;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> configure({
    required double rate,
    required double pitch,
    required double volume,
    TtsVoice? voice,
  }) async {
    config = (rate: rate, pitch: pitch, volume: volume, voice: voice);
  }

  @override
  Future<List<TtsVoice>> voices() async =>
      const [TtsVoice(name: 'en-us-x-test', locale: 'en-US')];
}

