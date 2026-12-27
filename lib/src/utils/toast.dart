import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';

class Toast {
  static void success(BuildContext context, String message) {
    Haptics.success();
    final colors = Theme.of(context).colorScheme;
    _showToast(
      context,
      message: message,
      color: colors.primaryContainer,
      onColor: colors.onPrimaryContainer,
      leading: Icon(
        Symbols.check_circle_rounded,
        fill: 1,
        color: colors.onPrimaryContainer,
      ),
    );
  }

  static void error(BuildContext context, String message) {
    Haptics.error();
    final colors = Theme.of(context).colorScheme;
    _showToast(
      context,
      message: message,
      color: colors.errorContainer,
      onColor: colors.onErrorContainer,
      leading: Icon(
        Symbols.error_rounded,
        fill: 1,
        color: colors.onErrorContainer,
      ),
    );
  }

  static void warning(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;
    _showToast(
      context,
      message: message,
      color: colors.tertiaryContainer,
      onColor: colors.onTertiaryContainer,
      leading: Icon(
        Symbols.warning_rounded,
        fill: 1,
        color: colors.onTertiaryContainer,
      ),
    );
  }

  static void loading(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;
    _showToast(
      context,
      message: message,
      color: colors.surfaceContainerHighest,
      onColor: colors.onSurface,
      leading: const LoadingIndicator(),
      duration: const Duration(seconds: 1),
    );
  }

  static void _showToast(
    BuildContext context, {
    required String message,
    required Color color,
    required Color onColor,
    required Widget leading,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          spacing: 12,
          children: [
            SizedBox.square(dimension: 24, child: leading),
            Expanded(
              child: Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodyLargeEmphasized?.copyWith(color: onColor),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        duration: duration,
      ),
    );
  }
}
