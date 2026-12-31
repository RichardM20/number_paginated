import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/page_cache.dart';
import 'package:number_paginated_list/src/core/pagination/page_source.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/models/page_result.dart';

/// Items that are fetched one page at a time.
class PagedPageSource<T> extends PageSource<T> {
  /// Creates the source.
  const PagedPageSource(
    this.fetchPage, {
    this.refreshKey,
    this.keepItemsWhileLoading = true,
    this.cachedPages = 0,
    this.prefetchNextPage = false,
  }) : assert(cachedPages >= 0);

  /// Fetches one page, counting from zero.
  final Future<PageResult<T>> Function(int page, int limit) fetchPage;

  /// Fetches again from the first page when it changes.
  final Object? refreshKey;

  /// Whether the items on screen stay there until the new ones arrive.
  final bool keepItemsWhileLoading;

  /// How many pages are remembered besides the current one.
  final int cachedPages;

  /// Whether the next page is fetched before the user asks for it.
  final bool prefetchNextPage;

  /// The current page and the next one also need a place.
  int get _cacheCapacity =>
      (cachedPages > 0 ? cachedPages + 1 : 0) + (prefetchNextPage ? 1 : 0);

  @override
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged) =>
      PagedPagination(this, limit, onPageChanged);
}

/// Paginates a [PagedPageSource].
class PagedPagination<T> extends Pagination<T> {
  /// Creates the pagination of a source, which loads when it starts.
  PagedPagination(this._source, super.limit, super.onPageChanged)
    : _cache = PageCache(_source._cacheCapacity);

  PagedPageSource<T> _source;
  final PageCache<T> _cache;

  /// The page being fetched in advance, to not ask for it twice.
  (int, Future<PageResult<T>>)? _prefetch;

  /// How many pages exist for sure when the total is unknown.
  int _seenPages = 0;

  /// The last page that [onPageChanged] was called with.
  int? _reportedPage;

  /// The user can move on without waiting for the current page.
  @override
  bool get canChangePage => totalPages > 0;

  @override
  void start({required bool showNow, int initialPage = 0}) {
    super.start(showNow: showNow, initialPage: initialPage);
    afterBuild(_restart);
  }

  @override
  void update(
    PagedPageSource<T> source,
    int limit, {
    required bool afterPageChange,
  }) {
    final mustRestart =
        limit != this.limit || source.refreshKey != _source.refreshKey;
    _source = source;
    _cache.capacity = source._cacheCapacity;
    setLimit(limit);
    if (mustRestart) {
      setLoading(keepItems: source.keepItemsWhileLoading);
      startPage = 0;
      afterBuild(_restart);
    }
  }

  @override
  void changeLimit(int limit) {
    if (limit == this.limit) return;
    setLimit(limit);
    startPage = 0;
    _restart();
  }

  @override
  void goToPage(int page) {
    final target = clampPage(page);
    if (totalPages == 0 || target == currentPage) return;
    _moveTo(target);
  }

  @override
  Future<void> refresh() {
    _forgetPages();
    return _fetch();
  }

  @override
  void retry() {
    if (!isLoading) unawaited(_fetch());
  }

  void _restart() {
    _forgetPages();
    _seenPages = 0;
    setPage(startPage);
    unawaited(_fetch());
  }

  void _forgetPages() {
    _cache.clear();
    _prefetch = null;
  }

  void _moveTo(int page) {
    setPage(page);
    if (_cache[page] case final items?) {
      cancelLoad();
      _show(items);
    } else {
      unawaited(_fetch());
    }
    _reportPage();
  }

  Future<void> _fetch() async {
    setLoading(keepItems: _source.keepItemsWhileLoading);
    notifyListeners();

    final page = currentPage;
    final result = await runLoad(() => _request(page));
    if (result == null) return;

    final isFirstLoad = totalPages == 0;
    _updateTotals(page, result);
    if (page > 0 && page >= totalPages) {
      // This page no longer exists, or it never did. Without a total, there
      // is no way to know which one is the last until the user gets there.
      final canGuess = result.totalItems != null || !isFirstLoad;
      return _moveTo(canGuess ? clampPage(page) : 0);
    }
    if (_source.cachedPages > 0) _cache[page] = result.items;
    _show(result.items);
    _reportPage();
  }

  /// Asks for [page], unless it is already on its way.
  Future<PageResult<T>> _request(int page) {
    if (_prefetch case (
      final prefetched,
      final result,
    ) when prefetched == page) {
      _prefetch = null;
      return result;
    }
    return _source.fetchPage(page, limit);
  }

  void _show(List<T> items) {
    setItems(items);
    setLoaded();
    notifyListeners();
    if (_source.prefetchNextPage) unawaited(_prefetchPage(currentPage + 1));
  }

  Future<void> _prefetchPage(int page) async {
    if (page >= totalPages || _cache.contains(page)) return;
    if (_prefetch case (final prefetched, _) when prefetched == page) return;

    // Being asynchronous, it also turns synchronous errors into futures.
    Future<PageResult<T>> fetch() async => _source.fetchPage(page, limit);
    final request = (page, fetch());
    _prefetch = request;
    try {
      final result = await request.$2;
      // It was used in the meantime, or everything was loaded again.
      if (isDisposed || !identical(_prefetch?.$2, request.$2)) return;
      _cache[page] = result.items;
      _prefetch = null;
    } catch (_) {
      // The user did not ask for this page. If they do, it is fetched again.
      if (identical(_prefetch?.$2, request.$2)) _prefetch = null;
    }
  }

  void _updateTotals(int page, PageResult<T> result) {
    if (result.totalItems case final totalItems?) {
      setTotals(pages: (totalItems / limit).ceil(), items: totalItems);
      return;
    }
    if (result.hasMore) {
      _seenPages = max(_seenPages, page + 2);
    } else {
      _seenPages = result.items.isEmpty ? page : page + 1;
    }
    setTotals(pages: _seenPages, items: null);
  }

  void _reportPage() {
    if (_reportedPage == currentPage) return;
    _reportedPage = currentPage;
    onPageChanged(currentPage);
  }
}
