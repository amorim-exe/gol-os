import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists a list of JSON objects under one SharedPreferences key.
class JsonListStore<T> {
  final SharedPreferences _prefs;
  final String _key;
  final T Function(Map<String, dynamic>) _fromJson;
  final Map<String, dynamic> Function(T) _toJson;

  JsonListStore(this._prefs, this._key, this._fromJson, this._toJson);

  List<T> read() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      // Corrupt data should never brick the head unit: start over empty.
      return [];
    }
  }

  Future<void> write(List<T> items) =>
      _prefs.setString(_key, jsonEncode(items.map(_toJson).toList()));
}
