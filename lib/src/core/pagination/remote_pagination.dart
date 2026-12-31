import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/in_memory_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/page_source.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';

/// Items that are fetched all at once.
class RemotePageSource<T> extends PageSource<T> {
  /// Creates the source.
  const RemotePageSource(this.fetchData, {this.totalPages});

  /// Fetches the items of every page.
  final Future<List<T>> Function() fetchData;

  /// Replaces the number of pages that results from the fetched items.
  final int? totalPages;

  @override
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged) =>
      RemotePagination(this, limit, onPageChanged);
}

/// Paginates a [RemotePageSource].
class RemotePagination<T> extends InMemoryPagination<T> {
  /// Creates the pagination of a source, which loads when it starts.
  RemotePagination(this._source, super.limit, super.onPageChanged);

  RemotePageSource<T> _source;

  @override
  int? get fixedTotalPages => _source.totalPages;

  @override
  void start({required bool showNow, int initialPage = 0}) {
    super.start(showNow: showNow, initialPage: initialPage);
    afterBuild(_restart);
  }

  @override
  void update(
    RemotePageSource<T> source,
    int limit, {
    required bool afterPageChange,
  }) {
    final limitChanged = limit != this.limit;
    _source = source;
    setLimit(limit);
    // Closures are different on every build, so there is no way to know if
    // fetchData changed. Only the rebuilds caused by onPageChanged are known
    // to be unrelated, and fetching on those would never end.
    if (limitChanged || !afterPageChange) {
      setLoading();
      afterBuild(_restart);
    }
  }

  @override
  Future<void> refresh() async {
    // Before the first load there is no current page to stay on.
    if (totalPages == 0) return _restart();
    setLoading(keepItems: true);
    notifyListeners();
    final items = await runLoad(_source.fetchData);
    if (items != null) replaceItems(items);
  }

  Future<void> _restart() async {
    setLoading();
    notifyListeners();
    final items = await runLoad(_source.fetchData);
    if (items != null) restart(items);
  }
}
