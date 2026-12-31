import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/in_memory_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/page_source.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';

/// Items that the app already has.
class LocalPageSource<T> extends PageSource<T> {
  /// Creates the source.
  const LocalPageSource(this.data);

  /// The items of every page.
  final List<T> data;

  @override
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged) =>
      LocalPagination(this, limit, onPageChanged);
}

/// Paginates a [LocalPageSource].
class LocalPagination<T> extends InMemoryPagination<T> {
  /// Creates the pagination of a source, which loads when it starts.
  LocalPagination(this._source, super.limit, super.onPageChanged);

  LocalPageSource<T> _source;

  @override
  void start({required bool showNow, int initialPage = 0}) {
    super.start(showNow: showNow, initialPage: initialPage);
    if (showNow) {
      setAllItems(_source.data);
      // The restart below still needs to know the initial page.
      setLoaded();
      startPage = initialPage;
    }
    afterBuild(_restart);
  }

  @override
  void update(
    LocalPageSource<T> source,
    int limit, {
    required bool afterPageChange,
  }) {
    final limitChanged = limit != this.limit;
    _source = source;
    setLimit(limit);
    if (!limitChanged &&
        (afterPageChange || listEquals(source.data, allItems))) {
      setAllItems(source.data);
    } else {
      afterBuild(_restart);
    }
  }

  @override
  Future<void> refresh() async => replaceItems(_source.data);

  void _restart() => restart(_source.data);
}
