import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';

/// How the home page shows the habits.
enum HomeView { day, week, history }

/// Remembers what the user chose on the settings page.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider._(this._box) {
    Haptics.enabled = haptics;
  }

  static const _themeModeKey = 'themeMode';
  static const _homeViewKey = 'homeView';
  static const _hapticsKey = 'haptics';

  final Box _box;

  /// Needs AppDatabase.init to have run. Only the app itself uses this box, not
  /// the home screen widget, so it can stay open.
  static Future<SettingsProvider> load() async =>
      SettingsProvider._(await Hive.openBox('settings'));

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[_box.get(_themeModeKey)] ?? ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) => _save(_themeModeKey, mode.name);

  HomeView get homeView =>
      HomeView.values.asNameMap()[_box.get(_homeViewKey)] ?? HomeView.week;

  Future<void> setHomeView(HomeView view) => _save(_homeViewKey, view.name);

  bool get haptics => _box.get(_hapticsKey) ?? true;

  Future<void> setHaptics(bool enabled) {
    Haptics.enabled = enabled;
    return _save(_hapticsKey, enabled);
  }

  Future<void> _save(String key, Object value) async {
    final saved = _box.put(key, value);
    notifyListeners();
    await saved;
  }
}
