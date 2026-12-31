import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/in_memory_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';

/// Items that the app already has.
class LocalDataSource<T> extends DataSource<T> {
  /// Creates the source.
  const LocalDataSource(this.data);

  /// The items of every page.
  final List<T> data;

  @override
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged) =>
  /// Creates the pagination of a source, which loads when it starts.
  LocalPagination(this, limit, onPageChanged);
}

/// Paginates a [LocalDataSource].
class LocalPagination<T> extends InMemoryPagination<T> {
  /// Creates the pagination of a source, which loads when it starts.
  LocalPagination(this._source, super.limit, super.onPageChanged);

  LocalDataSource<T> _source;

  @override
  void start({required bool showNow}) {
    if (showNow) {
      setState(isLoading: false);
      setAllItems(_source.data);
    }
    afterBuild(_restart);
  }

  @override
  void update(
    LocalDataSource<T> source,
    int limit, {
    required bool afterPageChange,
  }) {
    final limitChanged = limit != this.limit;
    _source = source;
    this.limit = limit;
    if (!limitChanged &&
        (afterPageChange || listEquals(source.data, allItems))) {
      setAllItems(source.data);
    } else {
      afterBuild(_restart);
    }
  }

  void _restart() => restart(_source.data);
}
