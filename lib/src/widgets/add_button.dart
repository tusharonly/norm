import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/motion.dart';
import 'package:norm/src/widgets/home_toolbar.dart';

/// A round floating button that springs into another shape while pressed.
class AddButton extends StatefulWidget {
  const AddButton({super.key, required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<AddButton> {
  static final _shape = MaterialShapeBorder(shape: MaterialShapes.circle);
  static final _pressedShape = MaterialShapeBorder(
    shape: MaterialShapes.cookie9Sided,
  );

  bool _isPressed = false;
  Timer? _release;

  void _onDown(PointerDownEvent event) {
    _release?.cancel();
    setState(() => _isPressed = true);
  }

  void _onUp(PointerEvent event) {
    // Leaves a quick tap enough time to show the other shape.
    _release = Timer(const Duration(milliseconds: 200), () {
      setState(() => _isPressed = false);
    });
  }

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Tooltip(
      message: widget.tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: Listener(
          onPointerDown: _onDown,
          onPointerUp: _onUp,
          onPointerCancel: _onUp,
          child: TweenAnimationBuilder(
            tween: Tween(end: _isPressed ? 1.0 : 0.0),
            duration: Motion.duration(context),
            curve: Motion.spring,
            builder: (context, progress, child) => Material(
              color: colors.primaryContainer,
              elevation: 3,
              shape: ShapeBorder.lerp(_shape, _pressedShape, progress),
              clipBehavior: Clip.antiAlias,
              // The shape is animated here already.
              animationDuration: Duration.zero,
              child: child,
            ),
            child: InkWell(
              onTap: () {
                Haptics.tap();
                widget.onPressed();
              },
              child: SizedBox.square(
                dimension: HomeToolbar.height,
                child: Icon(
                  Symbols.add_rounded,
                  size: 28,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
