import 'package:number_paginated_list/src/models/page_range.dart';

/// What a custom layout needs to draw a page and to control it.
class PageState<T> {
  /// Creates the state of a page.
  const PageState({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.limit,
    required this.range,
    required this.isLoading,
    required this.goToPage,
    required this.changeLimit,
    required this.refresh,
  });

  /// The items to draw.
  ///
  /// While another page loads, they are still the ones of the previous page.
  final List<T> items;

  /// The current page, starting at zero.
  final int page;

  /// How many pages are known to exist.
  final int totalPages;

  /// Number of items per page.
  final int limit;

  /// The position of [items] among all the items.
  final PageRange range;

  /// Whether [items] are about to be replaced.
  final bool isLoading;

  /// Moves to a page, starting at zero.
  final void Function(int page) goToPage;

  /// Changes the number of items per page and goes to the first page.
  ///
  /// Values that are not greater than zero are ignored.
  final void Function(int limit) changeLimit;

  /// Loads the items again without leaving the current page.
  final Future<void> Function() refresh;
}
