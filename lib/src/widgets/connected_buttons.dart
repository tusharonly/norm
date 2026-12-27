import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/motion.dart';

/// The Material 3 Expressive connected button group: options side by side,
/// where the selected ones turn into pills.
class ConnectedButtons<T> extends StatelessWidget {
  const ConnectedButtons({
    super.key,
    required this.options,
    required this.selected,
    required this.onPressed,
    this.multiSelect = false,
  });

  final Map<T, String> options;
  final Set<T> selected;
  final ValueChanged<T> onPressed;
  final bool multiSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 3,
      children: [
        for (final (index, option) in options.entries.indexed)
          Expanded(
            child: _button(
              context,
              option.key,
              option.value,
              isFirst: index == 0,
              isLast: index == options.length - 1,
            ),
          ),
      ],
    );
  }

  Widget _button(
    BuildContext context,
    T value,
    String label, {
    required bool isFirst,
    required bool isLast,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isSelected = selected.contains(value);
    const round = Radius.circular(24);
    const square = Radius.circular(8);

    return Semantics(
      button: true,
      selected: multiSelect ? null : isSelected,
      checked: multiSelect ? isSelected : null,
      inMutuallyExclusiveGroup: !multiSelect,
      child: AnimatedContainer(
        duration: Motion.duration(context),
        curve: Motion.spring,
        constraints: const BoxConstraints(minHeight: 48),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.horizontal(
            left: isSelected || isFirst ? round : square,
            right: isSelected || isLast ? round : square,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onPressed(value);
            },
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: theme.textTheme.labelLargeEmphasized?.copyWith(
                      color: isSelected
                          ? colors.onPrimary
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
