import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/providers/settings_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/utils/toast.dart';
import 'package:norm/src/widgets/connected_buttons.dart';
import 'package:norm/src/widgets/input_section.dart';
import 'package:norm/src/widgets/tile_group.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  PackageInfo? _packageInfo;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _packageInfo = packageInfo;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Symbols.arrow_back_rounded),
          onPressed: AppRouter.pop,
        ),
        title: Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmallEmphasized,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
          children: [
            InputSection(
              title: 'Theme',
              child: ConnectedButtons(
                options: const {
                  ThemeMode.system: 'System',
                  ThemeMode.light: 'Light',
                  ThemeMode.dark: 'Dark',
                },
                selected: {settings.themeMode},
                onPressed: settings.setThemeMode,
              ),
            ),
            const SizedBox(height: 28),
            InputSection(
              title: 'Haptics',
              child: TileGroup(
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    secondary: Icon(
                      Symbols.vibration_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      'Haptic feedback',
                      style: Theme.of(context).textTheme.titleMediumEmphasized,
                    ),
                    subtitle: const Text('Feel taps and drags'),
                    value: settings.haptics,
                    onChanged: (enabled) {
                      settings.setHaptics(enabled);
                      // Only felt when turning it on.
                      Haptics.click();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            InputSection(
              title: 'Your data',
              child: TileGroup(
                children: [
                  _buildTile(
                    icon: Symbols.download_rounded,
                    title: 'Export habits',
                    subtitle: 'Save all habits to a file',
                    onTap: _exportHabits,
                  ),
                  _buildTile(
                    icon: Symbols.upload_rounded,
                    title: 'Import habits',
                    subtitle: 'Restore habits from a file',
                    onTap: _importHabits,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            InputSection(
              title: 'Links',
              child: TileGroup(
                children: [
                  _buildTile(
                    icon: Symbols.bug_report_rounded,
                    title: 'Report an issue',
                    subtitle: 'Help me improve the app',
                    onTap: () =>
                        _launchUrl('https://github.com/tusharonly/Norm/issues'),
                  ),
                  _buildTile(
                    icon: Symbols.code_rounded,
                    title: 'Source code',
                    subtitle: 'Norm is open source',
                    onTap: () =>
                        _launchUrl('https://github.com/tusharonly/Norm'),
                  ),
                  _buildTile(
                    icon: Symbols.person_add_rounded,
                    title: 'Follow on GitHub',
                    subtitle: '@tusharonly',
                    onTap: () => _launchUrl('https://github.com/tusharonly'),
                  ),
                  _buildTile(
                    icon: Symbols.alternate_email_rounded,
                    title: 'Follow on X (Twitter)',
                    subtitle: '@tusharqwert',
                    onTap: () => _launchUrl('https://x.com/tusharqwert'),
                  ),
                  _buildTile(
                    icon: Symbols.shield_rounded,
                    title: 'Privacy policy',
                    onTap: () => _launchUrl(
                      'https://github.com/tusharonly/norm/blob/main/PRIVACY_POLICY.md',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            if (_packageInfo case final info?)
              Text(
                'Norm v${info.version}+${info.buildNumber}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: theme.textTheme.titleMediumEmphasized),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onTap,
    );
  }

  Future<void> _exportHabits() async {
    final provider = context.read<HabitsProvider>();

    if (!mounted) return;
    Toast.loading(context, 'Exporting habits...');

    final filePath = await provider.exportHabits();

    if (!mounted) return;

    if (filePath != null) {
      Toast.success(context, 'Habits exported successfully!');
    } else {
      Toast.warning(context, 'Export cancelled or failed');
    }
  }

  Future<void> _importHabits() async {
    final provider = context.read<HabitsProvider>();

    if (!mounted) return;
    Toast.loading(context, 'Importing habits...');

    final error = await provider.importHabits();

    if (!mounted) return;

    if (error == null) {
      Toast.success(context, 'Habits imported successfully!');
    } else {
      Toast.error(context, 'Import failed: $error');
    }
  }

  Future<void> _launchUrl(String url) async {
    try {
      await launchUrlString(url);
    } catch (e) {
      debugPrint('Could not open $url: $e');
    }
  }
}
