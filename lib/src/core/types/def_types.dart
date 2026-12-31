import 'package:flutter/widgets.dart';

/// Builds one item. `index` is its position within the page.
typedef ItemBuilder<T> =
    Widget Function(BuildContext context, int index, T item);

/// Builds the control that moves between pages. `index` is the current page,
/// starting at zero.
typedef PaginatorBuilder =
    Widget Function(
      BuildContext context,
      int index,
      int totalPages,
      void Function(int page) onPageChanged,
    );
