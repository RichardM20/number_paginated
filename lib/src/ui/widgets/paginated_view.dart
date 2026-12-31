import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';
import 'package:number_paginated_list/src/core/types/def_types.dart';
import 'package:number_paginated_list/src/ui/widgets/page_content.dart';
import 'package:number_paginator/number_paginator.dart';

/// Connects a [Pagination] to the widgets that show it and to the
/// [NumberPaginatorController] that moves it.
class PaginatedView<T> extends StatefulWidget {
  /// Creates the view of [dataSource].
  const PaginatedView({
    super.key,
    required this.limit,
    required this.dataSource,
    required this.builders,
    this.paginatorBuilder,
    this.paginatorController,
    this.onPageChanged,
  });

  /// Number of items per page.
  final int limit;

  /// Where the items come from.
  final DataSource<T> dataSource;

  /// How to show each state of a page.
  final ContentBuilders builders;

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

  /// Whether the next rebuild can come from the user's own `onPageChanged`.
  bool _isAfterPageChange = false;

  @override
  void initState() {
    super.initState();
    _attachController();
    _attachPagination();
  }

  @override
  void didUpdateWidget(covariant PaginatedView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paginatorController != oldWidget.paginatorController) {
      _detachController(oldWidget);
      _attachController();
    }
    if (widget.dataSource.runtimeType != oldWidget.dataSource.runtimeType) {
      _pagination.dispose();
      _attachPagination();
    } else {
      _pagination.update(
        widget.dataSource,
        widget.limit,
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
  }

  void _detachController(PaginatedView<T> owner) {
    _controller.removeListener(_onControllerMoved);
    if (owner.paginatorController == null) _controller.dispose();
  }

  void _attachPagination() {
    _pagination = widget.dataSource.createPagination(
      widget.limit,
      _reportPageChange,
    );
    _pagination.addListener(_onPaginationChanged);
    // A reused controller can still be on another page, and it cannot be moved
    // while building. In that case the items wait for the next frame.
    _pagination.start(showNow: _controller.currentPage == 0);
  }

  void _onPaginationChanged() {
    setState(() {});
    _syncController();
  }

  void _onControllerMoved() => _goToPage(_controller.currentPage);

  void _goToPage(int page) {
    // Custom paginators can outlive this widget as controller listeners.
    if (!mounted) return;
    _pagination.goToPage(page);
    _syncController();
  }

  void _syncController() {
    if (mounted) _controller.navigateToPage(_pagination.currentPage);
  }

  void _reportPageChange(int page) {
    final onPageChanged = widget.onPageChanged;
    if (onPageChanged == null) return;
    _isAfterPageChange = true;
    unawaited(
      WidgetsBinding.instance.endOfFrame.then(
        (_) => _isAfterPageChange = false,
      ),
    );
    onPageChanged(page);
  }

  Widget _buildPaginator(BuildContext context) =>
      widget.paginatorBuilder?.call(
        context,
        _pagination.currentPage,
        _pagination.totalPages,
        _goToPage,
      ) ??
      NumberPaginator(
        key: ObjectKey(_controller),
        controller: _controller,
        numberPages: _pagination.totalPages,
        initialPage: _pagination.clampPage(_controller.currentPage),
      );

  @override
  Widget build(BuildContext context) {
    final content = PageContent(
      pagination: _pagination,
      builders: widget.builders,
    );
    final isReady = _pagination.isReady;
    final canChangePage = _pagination.canChangePage;
    if (!isReady && !canChangePage) return content;

    return Column(
      children: [
        Flexible(
          // Lists shrink to their items, but messages take all the space.
          fit: isReady ? FlexFit.loose : FlexFit.tight,
          child: content,
        ),
        if (canChangePage) ...[
          const SizedBox(height: 10),
          _buildPaginator(context),
        ],
      ],
    );
  }
}
