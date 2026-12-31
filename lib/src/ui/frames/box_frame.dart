import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/ui/frames/view_frame.dart';

/// Places everything in a column, where the items take the space left.
class BoxFrame extends ViewFrame {
  /// Creates the frame.
  const BoxFrame({required this.canBeUnbounded});

  /// Whether the items can be laid out without a height limit, which happens
  /// inside another scrollable widget.
  final bool canBeUnbounded;

  @override
  Widget build({
    required Widget Function(bool isNested) content,
    required bool hasItems,
    required double spacing,
    Widget? top,
    Widget? bottom,
  }) {
    Widget build(bool isBounded) {
      final child = content(!isBounded);
      if (!hasItems && top == null && bottom == null) return child;
      return Column(
        mainAxisSize: isBounded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (top != null) ...[top, SizedBox(height: spacing)],
          Flexible(
            // Lists shrink to their items, but messages take all the space.
            fit: hasItems || !isBounded ? FlexFit.loose : FlexFit.tight,
            child: child,
          ),
          if (bottom != null) ...[SizedBox(height: spacing), bottom],
        ],
      );
    }

    if (!canBeUnbounded) return build(true);
    return LayoutBuilder(
      builder: (context, constraints) => build(constraints.hasBoundedHeight),
    );
  }

  @override
  Widget wrapMessage(Widget message) => message;

  @override
  Widget dim(Widget items) =>
      IgnorePointer(child: Opacity(opacity: 0.5, child: items));
}
