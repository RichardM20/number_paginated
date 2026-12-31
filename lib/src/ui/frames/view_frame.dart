import 'package:flutter/widgets.dart';

/// Places the items and the paginators, either in a box or among slivers.
abstract class ViewFrame {
  /// Lets subclasses be constant.
  const ViewFrame();

  /// Places [content] between the paginators that exist.
  ///
  /// [content] receives whether the items must take their full height because
  /// something outside does the scrolling. [hasItems] is false when it is a
  /// message, such as an error.
  Widget build({
    required Widget Function(bool isNested) content,
    required bool hasItems,
    required double spacing,
    Widget? top,
    Widget? bottom,
  });

  /// Adapts a message, such as an error, which is always a box.
  Widget wrapMessage(Widget message);

  /// Dims the items while others load.
  Widget dim(Widget items);
}
