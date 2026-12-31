import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/core/pagination/local_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/paged_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/remote_pagination.dart';
import 'package:number_paginated_list/src/models/page_state.dart';
import 'package:number_paginated_list/src/models/properties.dart';
import 'package:number_paginated_list/src/ui/frames/box_frame.dart';
import 'package:number_paginated_list/src/ui/widgets/item_layouts.dart';
import 'package:number_paginated_list/src/ui/widgets/page_content.dart';
import 'package:number_paginated_list/src/ui/widgets/paginated_view.dart';

/// A list or grid split into numbered pages, with local or remote data.
///
/// | Data | List | Grid |
/// | --- | --- | --- |
/// | In memory | [NumberPaginated.listView] | [NumberPaginated.gridView] |
/// | Fetched all at once | [NumberPaginated.listViewAsync] | [NumberPaginated.gridViewAsync] |
/// | Fetched page by page | [NumberPaginated.listViewPaged] | [NumberPaginated.gridViewPaged] |
///
/// For a table, cards or any other layout, use [NumberPaginated.custom].
/// Inside a [CustomScrollView], use `SliverNumberPaginated`.
class NumberPaginated<T> extends PaginatedView<T> {
  const NumberPaginated._({
    super.key,
    required super.limit,
    required super.source,
    required super.builders,
    super.onPageChanged,
    super.paginatorBuilder,
    super.paginatorController,
    super.initialPage,
    super.paginatorOptions,
    required super.frame,
  });

  /// Builds a paginated [ListView] from a list in memory.
  factory NumberPaginated.listView({
    Key? key,
    required NumberPaginatedProps<T> properties,
  }) => NumberPaginated._local(
    key,
    properties,
    listLayout<T, dynamic>(properties),
  );

  /// Builds a paginated [GridView] from a list in memory.
  factory NumberPaginated.gridView({
    Key? key,
    required NumberPaginatedProps<T> properties,
  }) => NumberPaginated._local(
    key,
    properties,
    gridLayout<T, dynamic>(properties),
  );

  /// Builds a paginated [ListView] from data that is fetched all at once.
  ///
  /// To fetch page by page, use [NumberPaginated.listViewPaged].
  factory NumberPaginated.listViewAsync({
    Key? key,
    required AsyncProperties<T> properties,
  }) => NumberPaginated._async(
    key,
    properties,
    listLayout<T, dynamic>(properties),
  );

  /// Builds a paginated [GridView] from data that is fetched all at once.
  ///
  /// To fetch page by page, use [NumberPaginated.gridViewPaged].
  factory NumberPaginated.gridViewAsync({
    Key? key,
    required AsyncProperties<T> properties,
  }) => NumberPaginated._async(
    key,
    properties,
    gridLayout<T, dynamic>(properties),
  );

  /// Builds a paginated [ListView] that fetches each page when it is needed.
  factory NumberPaginated.listViewPaged({
    Key? key,
    required PagedProperties<T> properties,
  }) => NumberPaginated._paged(key, properties, listLayout<T, T>(properties));

  /// Builds a paginated [GridView] that fetches each page when it is needed.
  factory NumberPaginated.gridViewPaged({
    Key? key,
    required PagedProperties<T> properties,
  }) => NumberPaginated._paged(key, properties, gridLayout<T, T>(properties));

  /// Builds the items with [builder], for example as a table or as cards.
  ///
  /// [builder] is called when there are items to draw. The first load, the
  /// errors and the lack of items are up to [onLoading], [onError] and
  /// [onEmpty], which have defaults except for the last one: without it,
  /// [builder] receives an empty list.
  ///
  /// If the items can be taller than the space available, make [builder]
  /// return a scrollable widget.
  NumberPaginated.custom({
    super.key,
    required super.source,
    required super.limit,
    required Widget Function(BuildContext context, PageState<T> state) builder,
    super.onPageChanged,
    super.paginatorBuilder,
    super.paginatorController,
    super.initialPage,
    super.paginatorOptions,
    Widget Function()? onLoading,
    Widget Function(BuildContext context, Widget child)? reloadingBuilder,
    Widget Function()? onEmpty,
    Widget Function(Object error, VoidCallback retry)? onError,
  }) : super(
         frame: const BoxFrame(canBeUnbounded: true),
         builders: ContentBuilders(
           items: (context, state, isNested) => builder(context, state),
           loading: onLoading,
           reloading: reloadingBuilder,
           empty: onEmpty,
           error: onError,
         ),
       );

  factory NumberPaginated._local(
    Key? key,
    NumberPaginatedProps<T> properties,
    PageLayout<T> layout,
  ) => NumberPaginated._(
    key: key,
    limit: properties.limit,
    source: LocalPageSource(properties.data),
    paginatorBuilder: properties.paginatorBuilder,
    paginatorController: properties.paginatorController,
    initialPage: properties.initialPage,
    paginatorOptions: properties.paginatorOptions,
    frame: BoxFrame(canBeUnbounded: properties.shrinkWrap),
    onPageChanged: properties.onPageChanged,
    builders: ContentBuilders(items: layout, empty: properties.onEmpty),
  );

  factory NumberPaginated._async(
    Key? key,
    AsyncProperties<T> properties,
    PageLayout<T> layout,
  ) => NumberPaginated._(
    key: key,
    limit: properties.limit,
    source: RemotePageSource(
      properties.fetchData,
      // Kept until 2.0.0.
      // ignore: deprecated_member_use_from_same_package
      totalPages: properties.totalCount,
    ),
    paginatorBuilder: properties.paginatorBuilder,
    paginatorController: properties.paginatorController,
    initialPage: properties.initialPage,
    paginatorOptions: properties.paginatorOptions,
    frame: BoxFrame(canBeUnbounded: properties.shrinkWrap),
    onPageChanged: properties.onPageChanged,
    builders: ContentBuilders(
      items: layout,
      loading: properties.onLoading,
      error: switch (properties.onError) {
        null => null,
        final onError => (error, _) => onError('$error'),
      },
      empty: properties.onEmpty,
    ),
  );

  factory NumberPaginated._paged(
    Key? key,
    PagedProperties<T> properties,
    PageLayout<T> layout,
  ) => NumberPaginated._(
    key: key,
    limit: properties.limit,
    source: PagedPageSource(
      properties.fetchPage,
      refreshKey: properties.refreshKey,
      keepItemsWhileLoading: properties.keepItemsWhileLoading,
      cachedPages: properties.cachedPages,
      prefetchNextPage: properties.prefetchNextPage,
    ),
    paginatorBuilder: properties.paginatorBuilder,
    paginatorController: properties.paginatorController,
    initialPage: properties.initialPage,
    paginatorOptions: properties.paginatorOptions,
    frame: BoxFrame(canBeUnbounded: properties.shrinkWrap),
    onPageChanged: properties.onPageChanged,
    builders: ContentBuilders(
      items: layout,
      loading: properties.onLoading,
      reloading: properties.reloadingBuilder,
      error: properties.onError,
      empty: properties.onEmpty,
    ),
  );
}
