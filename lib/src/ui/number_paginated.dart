import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/core/pagination/local_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/paged_pagination.dart';
import 'package:number_paginated_list/src/core/pagination/remote_pagination.dart';
import 'package:number_paginated_list/src/core/types/def_types.dart';
import 'package:number_paginated_list/src/models/properties.dart';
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
class NumberPaginated<T> extends PaginatedView<T> {
  const NumberPaginated._({
    super.key,
    required super.limit,
    required super.dataSource,
    required super.builders,
    super.onPageChanged,
    super.paginatorBuilder,
    super.paginatorController,
  });

  /// Builds a paginated [ListView] from a list in memory.
  factory NumberPaginated.listView({
    Key? key,
    required NumberPaginatedProps<T> properties,
  }) => NumberPaginated._local(key, properties, listLayout(properties));

  /// Builds a paginated [GridView] from a list in memory.
  factory NumberPaginated.gridView({
    Key? key,
    required NumberPaginatedProps<T> properties,
  }) => NumberPaginated._local(key, properties, gridLayout(properties));

  /// Builds a paginated [ListView] from data that is fetched all at once.
  ///
  /// To fetch page by page, use [NumberPaginated.listViewPaged].
  factory NumberPaginated.listViewAsync({
    Key? key,
    required AsyncProperties<T> properties,
  }) => NumberPaginated._async(key, properties, listLayout(properties));

  /// Builds a paginated [GridView] from data that is fetched all at once.
  ///
  /// To fetch page by page, use [NumberPaginated.gridViewPaged].
  factory NumberPaginated.gridViewAsync({
    Key? key,
    required AsyncProperties<T> properties,
  }) => NumberPaginated._async(key, properties, gridLayout(properties));

  /// Builds a paginated [ListView] that fetches each page when it is needed.
  factory NumberPaginated.listViewPaged({
    Key? key,
    required PagedProperties<T> properties,
  }) => NumberPaginated._paged(key, properties, listLayout(properties));

  /// Builds a paginated [GridView] that fetches each page when it is needed.
  factory NumberPaginated.gridViewPaged({
    Key? key,
    required PagedProperties<T> properties,
  }) => NumberPaginated._paged(key, properties, gridLayout(properties));

  factory NumberPaginated._local(
    Key? key,
    NumberPaginatedProps<T> properties,
    ListBuilder layout,
  ) => NumberPaginated._(
    key: key,
    limit: properties.limit,
    dataSource: LocalDataSource(properties.data),
    paginatorBuilder: properties.paginatorBuilder,
    paginatorController: properties.paginatorController,
    onPageChanged: properties.onPageChanged,
    builders: ContentBuilders(items: layout, empty: properties.onEmpty),
  );

  factory NumberPaginated._async(
    Key? key,
    AsyncProperties<T> properties,
    ListBuilder layout,
  ) => NumberPaginated._(
    key: key,
    limit: properties.limit,
    dataSource: RemoteDataSource(
      properties.fetchData,
      // Kept until 2.0.0.
      // ignore: deprecated_member_use_from_same_package
      totalPages: properties.totalCount,
    ),
    paginatorBuilder: properties.paginatorBuilder,
    paginatorController: properties.paginatorController,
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
    ListBuilder layout,
  ) => NumberPaginated._(
    key: key,
    limit: properties.limit,
    dataSource: PagedDataSource(
      properties.fetchPage,
      refreshKey: properties.refreshKey,
    ),
    paginatorBuilder: properties.paginatorBuilder,
    paginatorController: properties.paginatorController,
    onPageChanged: properties.onPageChanged,
    builders: ContentBuilders(
      items: layout,
      loading: properties.onLoading,
      error: properties.onError,
      empty: properties.onEmpty,
    ),
  );
}
