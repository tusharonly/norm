import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/motion.dart';
import 'package:norm/src/theme.dart';

/// Lays out [PickerSwatch]es in rows of equal width.
class PickerGrid extends StatelessWidget {
  const PickerGrid({super.key, required this.children});

  static const _columns = 4;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < children.length; row += _columns)
          Row(
            children: [
              for (var i = row; i < row + _columns; i++)
                Expanded(
                  child: i < children.length ? children[i] : const SizedBox(),
                ),
            ],
          ),
      ],
    );
  }
}

/// An option that grows and gets a check mark when selected.
class PickerSwatch extends StatelessWidget {
  const PickerSwatch({
    super.key,
    required this.label,
    required this.color,
    required this.shape,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final RoundedPolygon shape;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = isSelected ? 46.0 : 34.0;
    return Semantics(
      label: label,
      button: true,
      selected: isSelected,
      child: InkResponse(
        radius: 28,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
          height: 56,
          child: Center(
            child: AnimatedContainer(
              duration: Motion.duration(context),
              curve: Motion.spring,
              width: size,
              height: size,
              decoration: ShapeDecoration(
                color: color,
                shape: MaterialShapeBorder(shape: shape),
              ),
              child: isSelected
                  ? Icon(
                      Symbols.check_rounded,
                      size: 20,
                      color: HabitStyle.onColor(color),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
