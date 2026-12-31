import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/models/page_state.dart';
import 'package:number_paginated_list/src/ui/frames/sliver_frame.dart';
import 'package:number_paginated_list/src/ui/widgets/page_content.dart';
import 'package:number_paginated_list/src/ui/widgets/paginated_view.dart';

/// The version of `NumberPaginated` for a [CustomScrollView].
///
/// The items scroll together with everything else, so changing the page does
/// not move the scroll. Use `onPageChanged` to do it.
///
/// `reloadingBuilder` receives and returns a sliver. The other builders of
/// messages, such as `onLoading`, return normal widgets.
class SliverNumberPaginated<T> extends PaginatedView<T> {
  /// Builds the items as a [SliverList].
  SliverNumberPaginated.list({
    super.key,
    required super.source,
    required super.limit,
    required Widget Function(BuildContext context, int index, T item)
    itemBuilder,
    Widget? Function(BuildContext context, int index)? separatorBuilder,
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
         frame: const SliverFrame(),
         builders: ContentBuilders(
           items: (context, state, isNested) {
             Widget? build(BuildContext context, int index) =>
                 itemBuilder(context, index, state.items[index]);
             return separatorBuilder == null
                 ? SliverList.builder(
                   itemCount: state.items.length,
                   itemBuilder: build,
                 )
                 : SliverList.separated(
                   itemCount: state.items.length,
                   itemBuilder: build,
                   separatorBuilder: separatorBuilder,
                 );
           },
           loading: onLoading,
           reloading: reloadingBuilder,
           empty: onEmpty,
           error: onError,
         ),
       );

  /// Builds the items as a [SliverGrid].
  SliverNumberPaginated.grid({
    super.key,
    required super.source,
    required super.limit,
    required Widget Function(BuildContext context, int index, T item)
    itemBuilder,
    required SliverGridDelegate gridDelegate,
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
         frame: const SliverFrame(),
         builders: ContentBuilders(
           items:
               (context, state, isNested) => SliverGrid.builder(
                 gridDelegate: gridDelegate,
                 itemCount: state.items.length,
                 itemBuilder:
                     (context, index) =>
                         itemBuilder(context, index, state.items[index]),
               ),
           loading: onLoading,
           reloading: reloadingBuilder,
           empty: onEmpty,
           error: onError,
         ),
       );

  /// Builds the items with [builder], which must return a sliver.
  SliverNumberPaginated.custom({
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
         frame: const SliverFrame(),
         builders: ContentBuilders(
           items: (context, state, isNested) => builder(context, state),
           loading: onLoading,
           reloading: reloadingBuilder,
           empty: onEmpty,
           error: onError,
         ),
       );
}
