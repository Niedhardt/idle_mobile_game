import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'model/game_save.dart';

/// Keeps the save on the device.
class SaveStore {
  SaveStore(this._preferences);

  static const String _key = 'save';

  final SharedPreferences _preferences;
  String? _lastWritten;

  /// Returns null when there is no save, or it cannot be read.
  GameSave? load() {
    final text = _preferences.getString(_key);
    if (text == null) {
      return null;
    }
    _lastWritten = text;
    try {
      return GameSave.fromJson(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }

  /// Writes only when something changed since the last write.
  Future<void> save(GameSave save) async {
    final text = jsonEncode(save.toJson());
    if (text == _lastWritten) {
      return;
    }
    _lastWritten = text;
    await _preferences.setString(_key, text);
  }
}
