import 'package:shared_preferences/shared_preferences.dart';

/// Локальная «сессия» пользователя. Временное решение до недели 8,
/// когда вход будет через Firebase Authentication.
class SessionDataSource {
  SessionDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const _idKey = 'session.id';
  static const _emailKey = 'session.email';
  static const _nameKey = 'session.name';

  ({String id, String email, String name})? read() {
    final id = _prefs.getString(_idKey);
    final email = _prefs.getString(_emailKey);
    if (id == null || email == null) return null;
    return (id: id, email: email, name: _prefs.getString(_nameKey) ?? '');
  }

  Future<void> save({required String id, required String email, required String name}) async {
    await _prefs.setString(_idKey, id);
    await _prefs.setString(_emailKey, email);
    await _prefs.setString(_nameKey, name);
  }

  Future<void> clear() async {
    await _prefs.remove(_idKey);
    await _prefs.remove(_emailKey);
    await _prefs.remove(_nameKey);
  }
}
