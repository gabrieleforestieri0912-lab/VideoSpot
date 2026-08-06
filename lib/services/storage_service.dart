import 'package:shared_preferences/shared_preferences.dart';

/// User-level preferences that don't belong in Supabase (very lightweight).
class LocalStorageService {
  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  static const _kLastSpeed = 'pref.last_speed';
  static const _kLastRepeat = 'pref.last_repeat';
  static const _kShuffle = 'pref.shuffle';

  static Future<double> lastSpeed() async {
    final p = await _prefs;
    return p.getDouble(_kLastSpeed) ?? 1.0;
  }

  static Future<void> setLastSpeed(double v) async {
    final p = await _prefs;
    await p.setDouble(_kLastSpeed, v);
  }

  static Future<String> lastRepeatMode() async {
    final p = await _prefs;
    return p.getString(_kLastRepeat) ?? 'off';
  }

  static Future<void> setLastRepeatMode(String v) async {
    final p = await _prefs;
    await p.setString(_kLastRepeat, v);
  }

  static Future<bool> shuffle() async {
    final p = await _prefs;
    return p.getBool(_kShuffle) ?? false;
  }

  static Future<void> setShuffle(bool v) async {
    final p = await _prefs;
    await p.setBool(_kShuffle, v);
  }
}
