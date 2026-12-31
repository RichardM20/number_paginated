/// Remembers the pages used most recently, up to [capacity].
class PageCache<T> {
  /// Creates an empty cache.
  PageCache(this.capacity);

  /// How many pages it can hold.
  int capacity;

  // Maps keep the order of insertion, so the first page is the oldest one.
  final _pages = <int, List<T>>{};

  /// Whether the items of [page] are remembered.
  bool contains(int page) => _pages.containsKey(page);

  /// Returns the items of [page], or null if they are not remembered.
  List<T>? operator [](int page) {
    final items = _pages.remove(page);
    if (items != null) _pages[page] = items;
    return items;
  }

  /// Remembers the items of [page], and forgets the oldest ones if needed.
  void operator []=(int page, List<T> items) {
    _pages
      ..remove(page)
      ..[page] = items;
    while (_pages.length > capacity) {
      _pages.remove(_pages.keys.first);
    }
  }

  /// Forgets every page.
  void clear() => _pages.clear();
}
