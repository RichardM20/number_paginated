/// One page of items, as returned by `fetchPage`.
class PageResult<T> {
  /// Creates the result of an API that tells how many items exist.
  const PageResult({required this.items, required int this.totalItems})
    : assert(totalItems >= 0),
      hasMore = false;

  /// Creates the result of an API that only tells if there are more items.
  ///
  /// The paginator then shows the pages visited so far and the next one.
  const PageResult.withoutTotal({required this.items, required this.hasMore})
    : totalItems = null;

  /// The items of the requested page only.
  final List<T> items;

  /// How many items exist across all pages, or null if it is unknown.
  ///
  /// The number of pages is computed from this value and the page size.
  final int? totalItems;

  /// Whether there is another page. Only used when [totalItems] is null.
  final bool hasMore;
}
