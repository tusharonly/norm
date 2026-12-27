import 'package:material_ui/material_ui.dart';
import 'package:norm/src/pages/home_page.dart';
import 'package:norm/src/providers/settings_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/theme.dart';
import 'package:provider/provider.dart';

class NormApp extends StatelessWidget {
  const NormApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const HomePage(),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<SettingsProvider>().themeMode,
      debugShowCheckedModeBanner: false,
      navigatorKey: AppRouter.navigatorKey,
    );
  }
}
