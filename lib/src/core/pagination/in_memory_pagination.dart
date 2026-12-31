import 'package:flutter/foundation.dart';
import 'package:number_paginated_list/src/core/pagination/pagination.dart';

/// Splits into pages a list that is entirely in memory.
abstract class InMemoryPagination<T> extends Pagination<T> {
  /// Creates a pagination without items.
  InMemoryPagination(super.limit, super.onPageChanged);

  /// The items of every page.
  @protected
  List<T> get allItems => _allItems;
  List<T> _allItems = const [];

  /// Replaces the number of pages that results from the items.
  @protected
  int? get fixedTotalPages => null;

  /// Replaces every item without leaving the current page, if it still exists.
  @protected
  void setAllItems(List<T> items) {
    // A copy, to notice when the original list is modified in place.
    _allItems = List.of(items);
    setState(totalPages: fixedTotalPages ?? (items.length / limit).ceil());
    _showPage(clampPage(currentPage));
  }

  /// Replaces every item and goes to the first page.
  @protected
  void restart(List<T> items) {
    setState(currentPage: 0, isLoading: false);
    setAllItems(items);
    notifyListeners();
    onPageChanged(0);
  }

  @override
  void goToPage(int page) {
    final target = clampPage(page);
    if (!isReady || target == currentPage) return;
    _showPage(target);
    notifyListeners();
    onPageChanged(target);
  }

  void _showPage(int page) => setState(
    currentPage: page,
    items: allItems.skip(page * limit).take(limit).toList(),
  );
}
