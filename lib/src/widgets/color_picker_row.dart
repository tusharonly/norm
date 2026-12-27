import 'package:material_ui/material_ui.dart';
import 'package:norm/src/theme.dart';

class ColorPickerRow extends StatefulWidget {
  const ColorPickerRow({
    super.key,
    required this.onColorSelected,
    required this.selectedColor,
  });

  final ValueChanged<Color> onColorSelected;
  final Color selectedColor;

  @override
  State<ColorPickerRow> createState() => _ColorPickerRowState();
}

class _ColorPickerRowState extends State<ColorPickerRow> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        spacing: 16,
        children: List.generate(
          2,
          (index) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var color
                    in index == 0
                        ? AppColors.habitColors.sublist(0, 6)
                        : AppColors.habitColors.sublist(6))
                  GestureDetector(
                    onTap: () {
                      widget.onColorSelected(color);
                    },
                    child: Container(
                      width: 35,
                      height: 35,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: widget.selectedColor == color
                          ? Center(
                              child: Container(
                                width: 15,
                                height: 15,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(
                                        60,
                                      ),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
