import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/models/page_result.dart';

/// Items that are fetched one page at a time.
class PagedDataSource<T> extends DataSource<T> {
  /// Creates the source.
  const PagedDataSource(this.fetchPage, {this.refreshKey});

  /// Fetches one page, counting from zero.
  final Future<PageResult<T>> Function(int page, int limit) fetchPage;

  /// Fetches again from the first page when it changes.
  final Object? refreshKey;

  @override
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged) =>
  /// Creates the pagination of a source, which loads when it starts.
  PagedPagination(this, limit, onPageChanged);
}

/// Paginates a [PagedDataSource].
class PagedPagination<T> extends Pagination<T> {
  /// Creates the pagination of a source, which loads when it starts.
  PagedPagination(this._source, super.limit, super.onPageChanged);

  PagedDataSource<T> _source;

  /// The last page that [onPageChanged] was called with.
  int? _reportedPage;

  /// The user can move on without waiting for the current page.
  @override
  bool get canChangePage => totalPages > 0;

  @override
  void start({required bool showNow}) => afterBuild(_restart);

  @override
  void update(
    PagedDataSource<T> source,
    int limit, {
    required bool afterPageChange,
  }) {
    final mustRestart =
        limit != this.limit || source.refreshKey != _source.refreshKey;
    _source = source;
    this.limit = limit;
    if (mustRestart) {
      setState(isLoading: true);
      afterBuild(_restart);
    }
  }

  @override
  void goToPage(int page) {
    final target = clampPage(page);
    if (target == currentPage) return;
    setState(currentPage: target);
    unawaited(_fetch());
    _reportPage();
  }

  @override
  void retry() {
    if (!isLoading) unawaited(_fetch());
  }

  void _restart() {
    setState(currentPage: 0);
    unawaited(_fetch());
  }

  Future<void> _fetch() async {
    setState(isLoading: true);
    notifyListeners();

    final limit = this.limit;
    final result = await runLoad(() => _source.fetchPage(currentPage, limit));
    if (result == null) return;

    final totalPages = (result.totalItems / limit).ceil();
    if (currentPage > 0 && currentPage >= totalPages) {
      // Items were removed on the server and this page no longer exists.
      setState(totalPages: totalPages);
      return goToPage(totalPages - 1);
    }
    setState(isLoading: false, totalPages: totalPages, items: result.items);
    notifyListeners();
    if (_reportedPage != currentPage) _reportPage();
  }

  void _reportPage() {
    _reportedPage = currentPage;
    onPageChanged(currentPage);
  }
}
