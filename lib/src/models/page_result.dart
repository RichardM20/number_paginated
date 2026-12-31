/// One page of items, as returned by `PagedProperties.fetchPage`.
class PageResult<T> {
  /// Creates the result of fetching one page.
  const PageResult({required this.items, required this.totalItems})
    : assert(totalItems >= 0);

  /// The items of the requested page only.
  final List<T> items;

  /// How many items exist across all pages.
  ///
  /// The number of pages is computed from this value and the page size.
  final int totalItems;
}
