import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/ui/frames/view_frame.dart';

/// Places everything as slivers, for a [CustomScrollView].
class SliverFrame extends ViewFrame {
  /// Creates the frame.
  const SliverFrame();

  @override
  Widget build({
    required Widget Function(bool isNested) content,
    required bool hasItems,
    required double spacing,
    Widget? top,
    Widget? bottom,
  }) => SliverMainAxisGroup(
    slivers: [
      if (top != null)
        SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.only(bottom: spacing), child: top),
        ),
      content(true),
      if (bottom != null)
        SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.only(top: spacing), child: bottom),
        ),
    ],
  );

  @override
  Widget wrapMessage(Widget message) => SliverToBoxAdapter(child: message);

  @override
  Widget dim(Widget items) =>
      SliverIgnorePointer(sliver: SliverOpacity(opacity: 0.5, sliver: items));
}
