import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// How the home page shows the habits.
enum HomeView { day, week, history }

/// Remembers what the user chose on the settings page.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider._(this._box);

  static const _themeModeKey = 'themeMode';
  static const _homeViewKey = 'homeView';

  final Box _box;

  /// Needs AppDatabase.init to have run. Only the app itself uses this box, not
  /// the home screen widget, so it can stay open.
  static Future<SettingsProvider> load() async =>
      SettingsProvider._(await Hive.openBox('settings'));

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[_box.get(_themeModeKey)] ?? ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) => _save(_themeModeKey, mode);

  HomeView get homeView =>
      HomeView.values.asNameMap()[_box.get(_homeViewKey)] ?? HomeView.week;

  Future<void> setHomeView(HomeView view) => _save(_homeViewKey, view);

  Future<void> _save(String key, Enum value) async {
    final saved = _box.put(key, value.name);
    notifyListeners();
    await saved;
  }
}
