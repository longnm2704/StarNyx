import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Color of the active habit: persisted for the next launch and exposed as
/// [color] so the floating nav can follow it live.
class ActiveStarnyxColorCache {
  ActiveStarnyxColorCache(this._preferences)
    : color = ValueNotifier<Color?>(_read(_preferences));

  static const _colorKey = 'active_starnyx_color_value';

  final SharedPreferences _preferences;

  /// Null when there is no active habit (the nav then uses gold).
  final ValueNotifier<Color?> color;

  static Color? _read(SharedPreferences preferences) {
    final value = preferences.getInt(_colorKey);
    return value == null ? null : Color(value);
  }

  Color? readColor() => _read(_preferences);

  Future<void> saveColor(Color value) {
    color.value = value;
    return _preferences.setInt(_colorKey, value.toARGB32());
  }

  Future<void> clear() {
    color.value = null;
    return _preferences.remove(_colorKey);
  }
}
