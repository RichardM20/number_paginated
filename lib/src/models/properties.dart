import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/core/types/def_types.dart';
import 'package:number_paginated_list/src/models/page_result.dart';
import 'package:number_paginator/number_paginator.dart';

/// Options shared by every kind of data source.
class GeneralProperties<T> {
  /// Number of items per page. Must be greater than zero.
  final int limit;

  /// Called with the zero-based page once the first page is ready, and then
  /// each time the page changes.
  final void Function(int page)? onPageChanged;

  /// Builds each item. `index` is the position of the item within its page.
  final ItemBuilder<T> itemBuilder;

  /// Replaces the default [NumberPaginator].
  final PaginatorBuilder? paginatorBuilder;

  /// Controls the current page from outside the widget.
  ///
  /// Whoever creates the controller must dispose it.
  final NumberPaginatorController? paginatorController;

  /// Built while the items are loading.
  final Widget Function()? onLoading;

  /// Built in place of the list when there are no items at all.
  final Widget Function()? onEmpty;

  /// Padding around the items.
  final EdgeInsetsGeometry padding;

  /// Scroll physics of the list or grid.
  final ScrollPhysics physics;

  /// Scroll controller of the list or grid.
  final ScrollController? scrollController;

  /// Whether the list or grid takes only the space that its items need.
  final bool shrinkWrap;

  /// Direction in which the list or grid scrolls.
  final Axis scrollDirection;

  /// Whether the list or grid scrolls in reverse.
  final bool reverse;

  /// Builds the separators of a list. Grids ignore it.
  final Widget Function(BuildContext, int)? separatorBuilder;

  /// Layout of a grid. Lists ignore it.
  final SliverGridDelegate gridDelegate;

  /// Creates the options shared by every kind of data source.
  GeneralProperties({
    required this.limit,
    required this.itemBuilder,
    this.gridDelegate = const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: 8.0,
      crossAxisSpacing: 8.0,
      childAspectRatio: 1.0,
    ),
    this.onPageChanged,
    this.paginatorBuilder,
    this.paginatorController,
    this.onLoading,
    this.onEmpty,
    this.padding = const EdgeInsets.all(8.0),
    this.physics = const AlwaysScrollableScrollPhysics(),
    this.scrollController,
    this.shrinkWrap = false,
    this.scrollDirection = Axis.vertical,
    this.reverse = false,
    this.separatorBuilder,
  }) : assert(limit > 0, 'limit must be greater than zero');
}

/// Configures `NumberPaginated.listViewAsync` and
/// `NumberPaginated.gridViewAsync`, which fetch every item at once and
/// paginate them in memory.
///
/// If your API returns one page at a time, use [PagedProperties].
// Extends the dynamic version on purpose: giving `itemBuilder` the type T
// could stop code written for 1.0.x from compiling.
class AsyncProperties<T> extends GeneralProperties<dynamic> {
  /// Number of **pages** to show, despite its name.
  @Deprecated(
    'totalCount is used as a number of pages, not of items, and the extra '
    'pages are empty because fetchData is never asked for them. Remove it, or '
    'use NumberPaginated.listViewPaged/gridViewPaged with PagedProperties to '
    'fetch page by page. It will be removed in 2.0.0.',
  )
  final int? totalCount;

  /// Fetches all the items.
  ///
  /// It runs again when the parent rebuilds, except for rebuilds caused by
  /// [onPageChanged].
  final Future<List<T>> Function() fetchData;

  /// Built when [fetchData] fails, with the error as text.
  final Widget Function(String error)? onError;

  /// Creates the configuration for data that is fetched all at once.
  AsyncProperties({
    required super.itemBuilder,
    required super.limit,
    required this.fetchData,
    @Deprecated(
      'totalCount is used as a number of pages, not of items. Remove it, or '
      'use NumberPaginated.listViewPaged/gridViewPaged with PagedProperties '
      'to fetch page by page. It will be removed in 2.0.0.',
    )
    this.totalCount,
    super.onPageChanged,
    super.paginatorBuilder,
    super.paginatorController,
    super.onLoading,
    super.onEmpty,
    this.onError,
    super.padding,
    super.physics,
    super.scrollController,
    super.shrinkWrap,
    super.scrollDirection,
    super.reverse,
    super.separatorBuilder,
    super.gridDelegate,
  });
}

/// Configures `NumberPaginated.listView` and `NumberPaginated.gridView`,
/// which paginate items that are already in memory.
// Extends the dynamic version for the same reason as AsyncProperties.
class NumberPaginatedProps<T> extends GeneralProperties<dynamic> {
  /// All the items, across every page.
  final List<T> data;

  /// Never called, because local data cannot fail.
  @Deprecated(
    'onError has no effect on local data. Remove it. '
    'It will be removed in 2.0.0.',
  )
  final Widget Function(String error)? onError;

  /// Creates the configuration for local data.
  NumberPaginatedProps({
    required super.itemBuilder,
    required super.limit,
    required this.data,
    super.onPageChanged,
    super.paginatorBuilder,
    super.paginatorController,
    @Deprecated(
      'onLoading has no effect on local data. Remove it. '
      'It will be removed in 2.0.0.',
    )
    super.onLoading,
    super.onEmpty,
    @Deprecated(
      'onError has no effect on local data. Remove it. '
      'It will be removed in 2.0.0.',
    )
    this.onError,
    super.padding,
    super.physics,
    super.scrollController,
    super.shrinkWrap,
    super.scrollDirection,
    super.reverse,
    super.separatorBuilder,
    super.gridDelegate,
  });
}

/// Configures `NumberPaginated.listViewPaged` and
/// `NumberPaginated.gridViewPaged`, which ask the server for one page at a
/// time.
class PagedProperties<T> extends GeneralProperties<T> {
  /// Fetches one page. `page` starts at zero and `limit` is the page size.
  ///
  /// It runs when the page changes, when [limit] or [refreshKey] change, and
  /// when `retry` is called from [onError]. A rebuild of the parent does not
  /// run it.
  final Future<PageResult<T>> Function(int page, int limit) fetchPage;

  /// Change this value to go back to the first page and fetch it again, for
  /// example when a search text or a filter changes.
  final Object? refreshKey;

  /// Built when [fetchPage] fails. Call `retry` to ask for the same page.
  final Widget Function(Object error, VoidCallback retry)? onError;

  /// Creates the configuration for data that is fetched page by page.
  PagedProperties({
    required super.itemBuilder,
    required super.limit,
    required this.fetchPage,
    this.refreshKey,
    super.onPageChanged,
    super.paginatorBuilder,
    super.paginatorController,
    super.onLoading,
    super.onEmpty,
    this.onError,
    super.padding,
    super.physics,
    super.scrollController,
    super.shrinkWrap,
    super.scrollDirection,
    super.reverse,
    super.separatorBuilder,
    super.gridDelegate,
  });
}
