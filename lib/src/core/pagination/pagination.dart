import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/page_source.dart';
import 'package:number_paginated_list/src/models/page_range.dart';

/// Holds the current page and decides when its items are loaded.
///
/// It knows nothing about widgets, which listen to it to show its state.
abstract class Pagination<T> extends ChangeNotifier {
  /// Creates a pagination with nothing loaded yet.
  Pagination(this._limit, this.onPageChanged);

  /// Called with the zero-based page after listeners are notified.
  @protected
  final ValueChanged<int> onPageChanged;

  /// Number of items per page.
  int get limit => _limit;
  int _limit;

  /// The items that can be shown, which belong to [itemsPage].
  List<T> get items => _items;
  List<T> _items = const [];

  /// The page that [items] belong to.
  ///
  /// It is not [currentPage] while the next page loads.
  int get itemsPage => _itemsPage;
  int _itemsPage = 0;
  int _itemsStart = 0;

  /// The current page, starting at zero.
  int get currentPage => _currentPage;
  int _currentPage = 0;

  /// How many pages are known to exist, or zero before the first load.
  int get totalPages => _totalPages;
  int _totalPages = 0;

  /// How many items exist across all pages, or null if it is unknown.
  int? get totalItems => _totalItems;
  int? _totalItems;

  /// The position of [items] among all the items.
  PageRange get range => PageRange(
    first: items.isEmpty ? 0 : _itemsStart + 1,
    last: items.isEmpty ? 0 : _itemsStart + items.length,
    total: totalItems,
  );

  /// Whether items are being loaded.
  bool get isLoading => _isLoading;
  bool _isLoading = true;

  /// Whether [items] stay visible while others are loaded.
  bool get keepsItems => _keepsItems;
  bool _keepsItems = false;

  /// Why the last load failed, if it did.
  Object? get error => _error;
  Object? _error;

  /// Whether [items] can be shown.
  bool get hasItems => error == null && (!isLoading || keepsItems);

  /// Whether the user can move to another page now.
  bool get canChangePage => hasItems && totalPages > 0;

  /// The page to show after the first load.
  @protected
  int startPage = 0;

  int _loadId = 0;
  bool _isDisposed = false;

  /// Starts loading, to show [initialPage] first.
  ///
  /// It is called while building, so listeners must be notified later. When
  /// [showNow] is true, items already in memory can be available right away.
  @mustCallSuper
  void start({required bool showNow, int initialPage = 0}) {
    startPage = initialPage;
    _currentPage = initialPage;
  }

  /// Adopts the configuration of a rebuilt widget.
  ///
  /// It is called while building, so listeners must be notified later.
  /// [afterPageChange] tells if the rebuild can come from [onPageChanged].
  void update(
    covariant PageSource<T> source,
    int limit, {
    required bool afterPageChange,
  });

  /// Changes the number of items per page and goes to the first one.
  void changeLimit(int limit);

  /// Moves to [page], or to the closest one that exists.
  void goToPage(int page);

  /// Loads the items again without leaving the current page.
  ///
  /// It completes when loading ends, even if it fails.
  Future<void> refresh();

  /// Tries again after an error.
  void retry() {}

  /// Returns the closest page to [page] that exists.
  int clampPage(int page) =>
      totalPages <= 0 ? 0 : page.clamp(0, totalPages - 1);

  /// Changes the page size without loading anything.
  @protected
  void setLimit(int limit) => _limit = limit;

  /// Moves to [page] without loading anything.
  @protected
  void setPage(int page) => _currentPage = page;

  /// Changes how many pages and items exist. [items] is null if unknown.
  @protected
  void setTotals({required int pages, required int? items}) {
    _totalPages = pages;
    _totalItems = items;
  }

  /// Marks the start of a load.
  ///
  /// With [keepItems], the items on screen stay there in the meantime.
  @protected
  void setLoading({bool keepItems = false}) {
    _keepsItems = keepItems && hasItems && items.isNotEmpty;
    _isLoading = true;
    _error = null;
  }

  /// Shows the items of the current page.
  @protected
  void setItems(List<T> items) {
    _items = items;
    _itemsPage = currentPage;
    _itemsStart = currentPage * limit;
  }

  /// Marks the end of a successful load.
  @protected
  void setLoaded() {
    _isLoading = false;
    _keepsItems = false;
    _error = null;
    startPage = 0;
  }

  /// Runs [load] and returns its result, or null if it failed or if it is no
  /// longer needed because another load started.
  @protected
  Future<R?> runLoad<R extends Object>(Future<R> Function() load) async {
    final id = ++_loadId;
    try {
      final result = await load();
      return isDisposed || id != _loadId ? null : result;
    } catch (error) {
      if (!isDisposed && id == _loadId) {
        _isLoading = false;
        _keepsItems = false;
        _error = error;
        notifyListeners();
      }
      return null;
    }
  }

  /// Makes [runLoad] ignore the load that is in progress, if any.
  @protected
  void cancelLoad() => _loadId++;

  /// Whether [dispose] was called.
  @protected
  bool get isDisposed => _isDisposed;

  /// Runs [action] once the current build is over, unless disposed by then.
  @protected
  void afterBuild(VoidCallback action) => Future.microtask(() {
    if (!isDisposed) action();
  });

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
