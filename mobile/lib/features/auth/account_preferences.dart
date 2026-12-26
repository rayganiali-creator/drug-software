import 'package:shared_preferences/shared_preferences.dart';

class AccountPreferences implements SharedPreferences {
  AccountPreferences(this._prefs, String account, {this.onChanged})
    : _prefix = 'account.$account.';

  final SharedPreferences _prefs;
  final String _prefix;
  final void Function()? onChanged;
  Future<bool> _write(Future<bool> action) async {
    final ok = await action;
    if (ok) onChanged?.call();
    return ok;
  }

  @override
  Set<String> getKeys() => {
    for (final key in _prefs.getKeys())
      if (key.startsWith(_prefix)) key.substring(_prefix.length),
  };
  @override
  Object? get(String key) => _prefs.get(_prefix + key);
  @override
  bool containsKey(String key) => _prefs.containsKey(_prefix + key);
  @override
  bool? getBool(String key) => _prefs.getBool(_prefix + key);
  @override
  double? getDouble(String key) => _prefs.getDouble(_prefix + key);
  @override
  int? getInt(String key) => _prefs.getInt(_prefix + key);
  @override
  String? getString(String key) => _prefs.getString(_prefix + key);
  @override
  List<String>? getStringList(String key) =>
      _prefs.getStringList(_prefix + key);
  @override
  Future<bool> setBool(String key, bool value) =>
      _write(_prefs.setBool(_prefix + key, value));
  @override
  Future<bool> setDouble(String key, double value) =>
      _write(_prefs.setDouble(_prefix + key, value));
  @override
  Future<bool> setInt(String key, int value) =>
      _write(_prefs.setInt(_prefix + key, value));
  @override
  Future<bool> setString(String key, String value) =>
      _write(_prefs.setString(_prefix + key, value));
  @override
  Future<bool> setStringList(String key, List<String> value) =>
      _write(_prefs.setStringList(_prefix + key, value));
  @override
  Future<bool> remove(String key) => _write(_prefs.remove(_prefix + key));
  @override
  Future<bool> clear() async {
    final results = await Future.wait(getKeys().map(remove));
    return results.every((removed) => removed);
  }

  @override
  Future<bool> commit() async => true;
  @override
  Future<void> reload() => _prefs.reload();
}
