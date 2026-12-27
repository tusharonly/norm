import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/providers/settings_provider.dart';

/// A floating bar to switch between the home views. A pill marks the selected
/// one, and stretches on its way to another.
class HomeToolbar extends StatefulWidget {
  const HomeToolbar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const double height = 64;

  final HomeView selected;
  final ValueChanged<HomeView> onSelected;

  @override
  State<HomeToolbar> createState() => _HomeToolbarState();
}

class _HomeToolbarState extends State<HomeToolbar>
    with TickerProviderStateMixin {
  static const double _itemSize = 56;
  static const double _gap = 2;

  /// The edge of the pill in front goes ahead, and the other one catches up
  /// with a bounce.
  static final _lead = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 400,
  );
  static final _trail = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 200,
    ratio: 0.6,
  );

  late final _start = AnimationController.unbounded(
    vsync: this,
    value: _startOf(widget.selected),
  );
  late final _end = AnimationController.unbounded(
    vsync: this,
    value: _startOf(widget.selected) + _itemSize,
  );
  late final _pill = Listenable.merge([_start, _end]);

  static double _startOf(HomeView view) => view.index * (_itemSize + _gap);

  @override
  void didUpdateWidget(HomeToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected == oldWidget.selected) return;

    final start = _startOf(widget.selected);
    final end = start + _itemSize;
    if (MediaQuery.disableAnimationsOf(context)) {
      _start.value = start;
      _end.value = end;
      return;
    }
    final isForward = start > _start.value;
    _spring(_start, start, isForward ? _trail : _lead);
    _spring(_end, end, isForward ? _lead : _trail);
  }

  void _spring(
    AnimationController edge,
    double target,
    SpringDescription spring,
  ) => edge.animateWith(
    SpringSimulation(
      spring,
      edge.value,
      target,
      edge.velocity,
      snapToEnd: true,
    ),
  );

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  /// How much of the item at [view] the pill covers, from 0 to 1.
  double _coverage(HomeView view) {
    final start = _startOf(view);
    final overlap =
        math.min(start + _itemSize, _end.value) - math.max(start, _start.value);
    return (overlap / _itemSize).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.primary,
      elevation: 3,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.all((HomeToolbar.height - _itemSize) / 2),
        // Keeps the pill inside the bar when it bounces.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_itemSize / 2),
          child: AnimatedBuilder(
            animation: _pill,
            builder: (context, _) => Stack(
              children: [
                PositionedDirectional(
                  start: _start.value,
                  width: math.max(0, _end.value - _start.value),
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.onPrimary,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                Material(
                  type: MaterialType.transparency,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: _gap,
                    children: [
                      for (final view in HomeView.values)
                        _buildItem(
                          view,
                          Color.lerp(
                            colors.onPrimary,
                            colors.primary,
                            _coverage(view),
                          )!,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(HomeView view, Color color) {
    final (label, icon) = switch (view) {
      HomeView.day => ('Day', Symbols.check_circle_rounded),
      HomeView.week => ('Week', Symbols.calendar_view_week_rounded),
      HomeView.history => ('History', Symbols.history_rounded),
    };
    final isSelected = view == widget.selected;

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        selected: isSelected,
        inMutuallyExclusiveGroup: true,
        label: label,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            Haptics.select();
            widget.onSelected(view);
          },
          child: SizedBox.square(
            dimension: _itemSize,
            child: TweenAnimationBuilder(
              tween: Tween(end: isSelected ? 1.0 : 0.0),
              // Only the icon that gets selected moves.
              duration: isSelected && !MediaQuery.disableAnimationsOf(context)
                  ? const Duration(milliseconds: 500)
                  : Duration.zero,
              curve: Curves.easeInOut,
              builder: (_, progress, child) => Transform.rotate(
                // Turns back the clock.
                angle: view == HomeView.history ? -2 * math.pi * progress : 0,
                child: Transform.scale(
                  scale: 1 + 0.2 * math.sin(math.pi * progress),
                  child: child,
                ),
              ),
              child: Icon(icon, size: 26, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
