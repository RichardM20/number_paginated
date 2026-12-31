import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/models/page_range.dart';

/// Where the paginator goes.
enum PaginatorPosition {
  /// Above the items.
  top,

  /// Below the items.
  bottom,

  /// Above and below the items.
  both,

  /// Nowhere, for layouts that draw their own.
  hidden,
}

/// Configures what surrounds the page numbers.
class PaginatorOptions {
  /// Creates the options. By default there are only page numbers, at the
  /// bottom.
  const PaginatorOptions({
    this.position = PaginatorPosition.bottom,
    this.spacing = 10,
    this.maxWidth,
    this.pageSizes = const [],
    this.onPageSizeChanged,
    this.pageSizeBuilder,
    this.showRange = false,
    this.rangeBuilder,
  });

  /// Where the paginator goes.
  final PaginatorPosition position;

  /// Space between the paginator and the items.
  final double spacing;

  /// Width limit of the paginator, which stays centered.
  ///
  /// Without it, the page numbers take all the width. That can be too much on
  /// a wide screen.
  final double? maxWidth;

  /// Page sizes that the user can choose from, such as `[10, 25, 50]`.
  ///
  /// The selector is hidden when it is empty.
  final List<int> pageSizes;

  /// Called when the user chooses another page size.
  final void Function(int limit)? onPageSizeChanged;

  /// Replaces the page size selector. Call `onChanged` with the new size.
  final Widget Function(
    BuildContext context,
    int limit,
    void Function(int limit) onChanged,
  )?
  pageSizeBuilder;

  /// Whether to show a text such as "21-40 of 340", in the language of the
  /// app.
  final bool showRange;

  /// Replaces the text of [showRange].
  final Widget Function(BuildContext context, PageRange range)? rangeBuilder;
}
