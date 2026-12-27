import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/widgets/picker_grid.dart';

/// Picks a habit's colour.
class ColorPickerRow extends StatefulWidget {
  const ColorPickerRow({
    super.key,
    required this.onColorSelected,
    required this.selectedColor,
    required this.shape,
  });

  final ValueChanged<Color> onColorSelected;
  final Color selectedColor;

  /// The habit's shape, for the selected colour.
  final HabitShape shape;

  @override
  State<ColorPickerRow> createState() => _ColorPickerRowState();
}

class _ColorPickerRowState extends State<ColorPickerRow> {
  late final _options = {
    for (final option in AppColors.habitColors) option.color: option.name,
  };

  @override
  void initState() {
    super.initState();
    // Lets habits keep a colour that is no longer offered.
    _options.putIfAbsent(widget.selectedColor, () => 'Current color');
  }

  @override
  Widget build(BuildContext context) {
    return PickerGrid(
      children: [
        for (final MapEntry(key: color, value: name) in _options.entries)
          PickerSwatch(
            label: name,
            color: HabitStyle.color(context, color),
            shape: color == widget.selectedColor
                ? widget.shape.polygon
                : MaterialShapes.circle,
            isSelected: color == widget.selectedColor,
            onTap: () => widget.onColorSelected(color),
          ),
      ],
    );
  }
}
