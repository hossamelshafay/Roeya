import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class DesignOptionsSource {
  const DesignOptionsSource();

  static Map<String, dynamic>? _cached;
  static Future<Map<String, dynamic>>? _pending;

  Future<Map<String, dynamic>> load() {
    if (_cached case final cached?) return Future.value(cached);
    return _pending ??= _read();
  }

  Future<Map<String, dynamic>> _read() async {
    try {
      final text = await rootBundle.loadString(
        'assets/parity/design_forms.json',
      );
      return _cached = Map.unmodifiable(
        jsonDecode(text) as Map<String, dynamic>,
      );
    } finally {
      _pending = null;
    }
  }
}
