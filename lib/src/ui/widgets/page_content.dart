// material_ui needs Flutter 3.47, and number_paginator still builds on this
// library, so moving now would only drop users on older Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/core/types/def_types.dart';

/// How to build each state of a page.
class ContentBuilders {
  /// Creates the builders. Only [items] has no default.
  const ContentBuilders({
    required this.items,
    this.loading,
    this.empty,
    this.error,
  });

  /// Lays out the items.
  final ListBuilder items;

  /// Shown while loading.
  final Widget Function()? loading;

  /// Shown when there are no items.
  final Widget Function()? empty;

  /// Shown when loading fails.
  final Widget Function(Object error, VoidCallback retry)? error;
}

/// Shows the items of the current page, or why there are none.
class PageContent extends StatelessWidget {
  /// Creates the content of the current page of [pagination].
  const PageContent({
    super.key,
    required this.pagination,
    required this.builders,
  });

  /// The state to show.
  final Pagination<dynamic> pagination;

  /// How to show it.
  final ContentBuilders builders;

  @override
  Widget build(BuildContext context) {
    if (pagination.isLoading) {
      return builders.loading?.call() ??
          const Center(child: CircularProgressIndicator.adaptive());
    }
    if (pagination.error case final error?) {
      return builders.error?.call(error, pagination.retry) ??
          Center(
            child: Text(
              '$error',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          );
    }
    if (pagination.totalPages <= 0) {
      if (builders.empty case final empty?) return empty();
    }
    // Without the key, a page would keep the scroll position of the previous
    // one, and its items would inherit the state of the ones they replace.
    return KeyedSubtree(
      key: ValueKey(pagination.currentPage),
      child: builders.items(context, pagination.items),
    );
  }
}
