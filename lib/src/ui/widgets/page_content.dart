// material_ui needs Flutter 3.47, and number_paginator still builds on this
// library, so moving now would only drop users on older Flutter versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/models/page_state.dart';
import 'package:number_paginated_list/src/ui/frames/view_frame.dart';

/// Lays out the items of one page.
///
/// `isNested` is true when something outside does the scrolling.
typedef PageLayout<T> =
    Widget Function(BuildContext context, PageState<T> state, bool isNested);

/// How to build each state of a page.
class ContentBuilders<T> {
  /// Creates the builders. Only [items] has no default.
  const ContentBuilders({
    required this.items,
    this.loading,
    this.reloading,
    this.empty,
    this.error,
  });

  /// Lays out the items.
  final PageLayout<T> items;

  /// Shown while loading, when there is nothing else to show.
  final Widget Function()? loading;

  /// Wraps the previous items while others load.
  final Widget Function(BuildContext context, Widget child)? reloading;

  /// Shown when there are no items.
  final Widget Function()? empty;

  /// Shown when loading fails.
  final Widget Function(Object error, VoidCallback retry)? error;
}

/// Shows the items of the current page, or why there are none.
class PageContent<T> extends StatelessWidget {
  /// Creates the content of the current page of [pagination].
  const PageContent({
    super.key,
    required this.pagination,
    required this.state,
    required this.builders,
    required this.frame,
    required this.isNested,
  });

  /// Tells what to show.
  final Pagination<T> pagination;

  /// What [builders] receive.
  final PageState<T> state;

  /// How to show it.
  final ContentBuilders<T> builders;

  /// Adapts the messages to the place where they go.
  final ViewFrame frame;

  /// Whether something outside does the scrolling.
  final bool isNested;

  @override
  Widget build(BuildContext context) {
    if (pagination.error case final error?) {
      return frame.wrapMessage(
        builders.error?.call(error, pagination.retry) ??
            Center(
              child: Text(
                '$error',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
      );
    }
    if (!pagination.hasItems) {
      return frame.wrapMessage(
        builders.loading?.call() ??
            const Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    // A page can also be empty when the total is wrong or out of date.
    if (pagination.items.isEmpty) {
      if (builders.empty case final empty?) return frame.wrapMessage(empty());
    }

    // Without the key, a page would keep the scroll position of the previous
    // one, and its items would inherit the state of the ones they replace.
    final page = KeyedSubtree(
      key: ValueKey(pagination.itemsPage),
      child: builders.items(context, state, isNested),
    );
    // The key keeps the scroll position when the items are dimmed.
    return _Reloading(
      isActive: pagination.isLoading,
      builder: builders.reloading ?? (context, child) => frame.dim(child),
      child: page,
    );
  }
}

/// Wraps [child] while [isActive], without losing its state.
class _Reloading extends StatefulWidget {
  const _Reloading({
    required this.isActive,
    required this.builder,
    required this.child,
  });

  final bool isActive;
  final Widget Function(BuildContext context, Widget child) builder;
  final Widget child;

  @override
  State<_Reloading> createState() => _ReloadingState();
}

class _ReloadingState extends State<_Reloading> {
  final _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    return widget.isActive ? widget.builder(context, child) : child;
  }
}
