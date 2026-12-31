import 'package:meta/meta.dart';
import 'package:number_paginated_list/src/core/pagination/local_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/paged_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/core/pagination/remote_pagination.dart';
import 'package:number_paginated_list/src/models/page_result.dart';

/// Where a paginated widget gets its items from.
///
/// To support a new kind of data, implement this class together with its
/// [Pagination]. The widgets do not depend on any particular implementation.
abstract class PageSource<T> {
  /// Lets subclasses be constant.
  const PageSource();

  /// Paginates a list that is already in memory.
  const factory PageSource.items(List<T> items) = LocalPageSource<T>;

  /// Fetches every item at once and paginates them in memory.
  ///
  /// It fetches again when the parent widget rebuilds, except for rebuilds
  /// caused by `onPageChanged`.
  const factory PageSource.all(Future<List<T>> Function() fetchData) =
      RemotePageSource<T>;

  /// Fetches each page when it is needed. Pages start at zero.
  ///
  /// `PagedProperties` explains the other options.
  const factory PageSource.pages(
    Future<PageResult<T>> Function(int page, int limit) fetchPage, {
    Object? refreshKey,
    bool keepItemsWhileLoading,
    int cachedPages,
    bool prefetchNextPage,
  }) = PagedPageSource<T>;

  /// Creates the object that paginates this kind of data.
  @internal
  Pagination<T> createPagination(
    int limit,
    void Function(int page) onPageChanged,
  );
}
