import 'package:material_ui/material_ui.dart';

/// A list of separate tiles that together read as one rounded block.
class TileGroup extends StatelessWidget {
  const TileGroup({super.key, required this.children, this.color});

  final List<Widget> children;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(28);
    const inner = Radius.circular(6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 3,
      children: [
        for (final (index, child) in children.indexed)
          Material(
            color: color ?? Theme.of(context).colorScheme.surfaceContainer,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.vertical(
              top: index == 0 ? outer : inner,
              bottom: index == children.length - 1 ? outer : inner,
            ),
            child: child,
          ),
      ],
    );
  }
}
