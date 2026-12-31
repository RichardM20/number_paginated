import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/core/pagination/page_source.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/core/types/def_types.dart';
import 'package:number_paginated_list/src/models/number_paginated_controller.dart';
import 'package:number_paginated_list/src/models/page_state.dart';
import 'package:number_paginated_list/src/models/paginator_options.dart';
import 'package:number_paginated_list/src/ui/frames/view_frame.dart';
import 'package:number_paginated_list/src/ui/widgets/page_content.dart';
import 'package:number_paginated_list/src/ui/widgets/page_numbers.dart';
import 'package:number_paginated_list/src/ui/widgets/paginator_bar.dart';
import 'package:number_paginator/number_paginator.dart';

/// Connects a [Pagination] to the widgets that show it and to the
/// [NumberPaginatorController] that moves it.
class PaginatedView<T> extends StatefulWidget {
  /// Creates the view of [source].
  const PaginatedView({
    super.key,
    required this.limit,
    required this.source,
    required this.builders,
    required this.frame,
    this.initialPage = 0,
    this.paginatorOptions = const PaginatorOptions(),
    this.paginatorBuilder,
    this.paginatorController,
    this.onPageChanged,
  }) : assert(limit > 0, 'limit must be greater than zero'),
       assert(initialPage >= 0, 'initialPage cannot be negative');

  /// Number of items per page.
  final int limit;

  /// Where the items come from.
  final PageSource<T> source;

  /// How to show each state of a page.
  final ContentBuilders<T> builders;

  /// Where the items and the paginator go.
  final ViewFrame frame;

  /// The page to show first, starting at zero.
  final int initialPage;

  /// Position of the paginator, page size selector and range of items.
  final PaginatorOptions paginatorOptions;

  /// Replaces the default [NumberPaginator].
  final PaginatorBuilder? paginatorBuilder;

  /// Moves between pages from outside the widget.
  final NumberPaginatorController? paginatorController;

  /// Called with the zero-based page each time it changes.
  final void Function(int page)? onPageChanged;

  @override
  State<PaginatedView<T>> createState() => _PaginatedViewState<T>();
}

class _PaginatedViewState<T> extends State<PaginatedView<T>> {
  late NumberPaginatorController _controller;
  late Pagination<T> _pagination;

  /// The page size, which the user can change.
  late int _limit;

  /// Whether the next rebuild can come from the user's own `onPageChanged`.
  bool _isAfterPageChange = false;

  @override
  void initState() {
    super.initState();
    _limit = widget.limit;
    _attachController();
    _attachPagination(widget.initialPage);
  }

  @override
  void didUpdateWidget(covariant PaginatedView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.limit != oldWidget.limit) _limit = widget.limit;
    if (widget.paginatorController != oldWidget.paginatorController) {
      _detachController(oldWidget);
      _attachController();
    }
    if (widget.source.runtimeType != oldWidget.source.runtimeType) {
      _pagination.dispose();
      _attachPagination(0);
    } else {
      _pagination.update(
        widget.source,
        _limit,
        afterPageChange: _isAfterPageChange,
      );
    }
    // Moving the controller notifies other widgets, so it waits for the build.
    scheduleMicrotask(_syncController);
  }

  @override
  void dispose() {
    _detachController(widget);
    _pagination.dispose();
    super.dispose();
  }

  void _attachController() {
    _controller = widget.paginatorController ?? NumberPaginatorController();
    _controller.addListener(_onControllerMoved);
    if (_controller case final NumberPaginatedController controller) {
      controller.attach(_refresh);
    }
  }

  void _detachController(PaginatedView<T> owner) {
    _controller.removeListener(_onControllerMoved);
    if (_controller case final NumberPaginatedController controller) {
      controller.detach(_refresh);
    }
    if (owner.paginatorController == null) _controller.dispose();
  }

  void _attachPagination(int initialPage) {
    _pagination = widget.source.createPagination(_limit, _reportPageChange);
    _pagination.addListener(_onPaginationChanged);
    // A reused controller can still be on another page, and it cannot be moved
    // while building. In that case the items wait for the next frame.
    _pagination.start(
      showNow: _controller.currentPage == initialPage,
      initialPage: initialPage,
    );
  }

  void _onPaginationChanged() {
    setState(() {});
    _syncController();
  }

  void _onControllerMoved() {
    // NumberPaginator moves the controller to its own initial page when it is
    // built. That is not a choice of the user, so it is undone.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      return scheduleMicrotask(_syncController);
    }
    _goToPage(_controller.currentPage);
  }

  Future<void> _refresh() => _pagination.refresh();

  void _goToPage(int page) {
    // Custom paginators can outlive this widget as controller listeners.
    if (!mounted) return;
    _pagination.goToPage(page);
    _syncController();
  }

  void _syncController() {
    if (mounted) _controller.navigateToPage(_pagination.currentPage);
  }

  void _changeLimit(int limit) {
    if (!mounted || limit <= 0 || limit == _limit) return;
    _limit = limit;
    _pagination.changeLimit(limit);
    _notify(widget.paginatorOptions.onPageSizeChanged, limit);
  }

  void _reportPageChange(int page) => _notify(widget.onPageChanged, page);

  /// Calls [callback], which can make the parent rebuild this widget.
  void _notify(void Function(int value)? callback, int value) {
    if (callback == null) return;
    _isAfterPageChange = true;
    unawaited(
      WidgetsBinding.instance.endOfFrame.then(
        (_) => _isAfterPageChange = false,
      ),
    );
    callback(value);
  }

  Widget _buildPaginator(BuildContext context) =>
      widget.paginatorBuilder?.call(
        context,
        _pagination.currentPage,
        _pagination.totalPages,
        _goToPage,
      ) ??
      PageNumbers(
        controller: _controller,
        totalPages: _pagination.totalPages,
        initialPage: _pagination.clampPage(_controller.currentPage),
      );

  Widget _buildBar(BuildContext context) => PaginatorBar(
    paginator: _buildPaginator(context),
    options: widget.paginatorOptions,
    range: _pagination.range,
    limit: _limit,
    onLimitChanged: _changeLimit,
  );

  PageState<T> get _state => PageState(
    items: _pagination.items,
    page: _pagination.currentPage,
    totalPages: _pagination.totalPages,
    limit: _limit,
    range: _pagination.range,
    isLoading: _pagination.isLoading,
    goToPage: _goToPage,
    changeLimit: _changeLimit,
    refresh: _refresh,
  );

  @override
  Widget build(BuildContext context) {
    final options = widget.paginatorOptions;
    final canChangePage = _pagination.canChangePage;
    final showsTop =
        canChangePage &&
        (options.position == PaginatorPosition.top ||
            options.position == PaginatorPosition.both);
    final showsBottom =
        canChangePage &&
        (options.position == PaginatorPosition.bottom ||
            options.position == PaginatorPosition.both);

    return widget.frame.build(
      content:
          (isNested) => PageContent(
            pagination: _pagination,
            state: _state,
            builders: widget.builders,
            frame: widget.frame,
            isNested: isNested,
          ),
      hasItems: _pagination.hasItems,
      spacing: options.spacing,
      top: showsTop ? _buildBar(context) : null,
      bottom: showsBottom ? _buildBar(context) : null,
    );
  }
}
