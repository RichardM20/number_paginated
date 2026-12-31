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
    setTotals(
      pages: fixedTotalPages ?? (items.length / limit).ceil(),
      items: items.length,
    );
    _showPage(clampPage(currentPage));
  }

  /// Replaces every item and goes to the starting page.
  @protected
  void restart(List<T> items) {
    setPage(startPage);
    setAllItems(items);
    setLoaded();
    notifyListeners();
    onPageChanged(currentPage);
  }

  /// Replaces every item and stays on the current page, if it still exists.
  @protected
  void replaceItems(List<T> items) {
    final page = currentPage;
    setAllItems(items);
    setLoaded();
    notifyListeners();
    if (currentPage != page) onPageChanged(currentPage);
  }

  @override
  void changeLimit(int limit) {
    if (limit == this.limit) return;
    setLimit(limit);
    // A load in progress uses the new limit when it ends.
    if (!hasItems) return;
    final page = currentPage;
    setPage(0);
    setAllItems(allItems);
    notifyListeners();
    if (page != 0) onPageChanged(0);
  }

  @override
  void goToPage(int page) {
    final target = clampPage(page);
    if (!hasItems || target == currentPage) return;
    _showPage(target);
    notifyListeners();
    onPageChanged(target);
  }

  void _showPage(int page) {
    setPage(page);
    setItems(allItems.skip(page * limit).take(limit).toList());
  }
}
