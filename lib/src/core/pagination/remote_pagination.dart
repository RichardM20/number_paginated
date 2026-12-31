import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/in_memory_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';

/// Items that are fetched all at once.
class RemoteDataSource<T> extends DataSource<T> {
  /// Creates the source.
  const RemoteDataSource(this.fetchData, {this.totalPages});

  /// Fetches the items of every page.
  final Future<List<T>> Function() fetchData;

  /// Replaces the number of pages that results from the fetched items.
  final int? totalPages;

  @override
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged) =>
  /// Creates the pagination of a source, which loads when it starts.
  RemotePagination(this, limit, onPageChanged);
}

/// Paginates a [RemoteDataSource].
class RemotePagination<T> extends InMemoryPagination<T> {
  /// Creates the pagination of a source, which loads when it starts.
  RemotePagination(this._source, super.limit, super.onPageChanged);

  RemoteDataSource<T> _source;

  @override
  int? get fixedTotalPages => _source.totalPages;

  @override
  void start({required bool showNow}) => afterBuild(_fetch);

  @override
  void update(
    RemoteDataSource<T> source,
    int limit, {
    required bool afterPageChange,
  }) {
    final limitChanged = limit != this.limit;
    _source = source;
    this.limit = limit;
    // Closures are different on every build, so there is no way to know if
    // fetchData changed. Only the rebuilds caused by onPageChanged are known
    // to be unrelated, and fetching on those would never end.
    if (limitChanged || !afterPageChange) {
      setState(isLoading: true);
      afterBuild(_fetch);
    }
  }

  Future<void> _fetch() async {
    final items = await runLoad(_source.fetchData);
    if (items != null) restart(items);
  }
}
