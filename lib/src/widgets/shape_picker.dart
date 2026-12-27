import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/widgets/picker_grid.dart';

/// Picks the shape of a habit's completed days.
class ShapePicker extends StatelessWidget {
  const ShapePicker({
    super.key,
    required this.onShapeSelected,
    required this.selectedShape,
    required this.color,
  });

  final ValueChanged<HabitShape> onShapeSelected;
  final HabitShape selectedShape;

  /// The habit's colour.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final habitColor = HabitStyle.color(context, color);
    return PickerGrid(
      children: [
        for (final shape in HabitShape.values)
          PickerSwatch(
            label: '${shape.name[0].toUpperCase()}${shape.name.substring(1)}',
            color: habitColor.withValues(
              alpha: shape == selectedShape ? 1 : 0.4,
            ),
            shape: shape.polygon,
            isSelected: shape == selectedShape,
            onTap: () => onShapeSelected(shape),
          ),
      ],
    );
  }
}
