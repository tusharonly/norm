import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

const _outer = Radius.circular(28);
const _inner = Radius.circular(6);

/// A list of separate tiles that together read as one rounded block.
class TileGroup extends StatelessWidget {
  const TileGroup({super.key, required this.children, this.color});

  static const spacing = 3.0;

  final List<Widget> children;
  final Color? color;

  /// The corners of the tile at [index] in a group of [count].
  static BorderRadius borderRadiusAt(int index, int count) =>
      BorderRadius.vertical(
        top: index == 0 ? _outer : _inner,
        bottom: index == count - 1 ? _outer : _inner,
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        for (final (index, child) in children.indexed)
          GroupedTile(
            borderRadius: borderRadiusAt(index, children.length),
            color: color,
            child: child,
          ),
      ],
    );
  }
}

/// One tile of a [TileGroup], for lists that lay out the tiles themselves.
class GroupedTile extends StatelessWidget {
  const GroupedTile({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(_inner),
    this.color,
    this.lift = 0,
  });

  final Widget child;

  /// By default the corners of a tile in the middle of the group.
  final BorderRadius borderRadius;
  final Color? color;

  /// How far the tile is picked up out of the group, from 0 to 1.
  final double lift;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final resting = color ?? colors.surfaceContainer;

    return Material(
      color: Color.lerp(resting, colors.surfaceContainerHighest, lift),
      elevation: 6 * lift,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.lerp(
        borderRadius,
        const BorderRadius.all(_outer),
        lift,
      ),
      child: child,
    );
  }
}

/// Rounds the outer corners of a vertical sliver list of [GroupedTile]s, each
/// followed by [TileGroup.spacing].
///
/// This clips the block as a whole, so that its corners are also right while
/// the tiles move around during a reorder.
class SliverTileGroup extends SingleChildRenderObjectWidget {
  const SliverTileGroup({super.key, required Widget sliver})
    : super(child: sliver);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverTileGroup();
}

class _RenderSliverTileGroup extends RenderProxySliver {
  final _clipLayer = LayerHandle<ClipRRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!geometry!.visible) {
      _clipLayer.layer = null;
      return;
    }
    final block = Rect.fromLTWH(
      0,
      -constraints.scrollOffset,
      constraints.crossAxisExtent,
      geometry!.scrollExtent - TileGroup.spacing,
    );
    _clipLayer.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      block,
      RRect.fromRectAndRadius(block, _outer),
      super.paint,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  void dispose() {
    _clipLayer.layer = null;
    super.dispose();
  }
}
