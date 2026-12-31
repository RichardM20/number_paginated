import 'package:meta/meta.dart';
import 'package:number_paginator/number_paginator.dart';

/// A [NumberPaginatorController] that can also load the current page again.
///
/// Pass it as `paginatorController`. Whoever creates it must dispose it.
class NumberPaginatedController extends NumberPaginatorController {
  /// Creates a controller. Until it is passed to a widget, [refresh] does
  /// nothing.
  NumberPaginatedController();

  final _refreshers = <Future<void> Function()>{};

  /// Loads the items again without leaving the current page, for example after
  /// editing one of them.
  ///
  /// It completes when loading ends, so it works with a `RefreshIndicator`.
  /// If loading fails, the widget shows the error.
  Future<void> refresh() =>
      Future.wait([for (final refresh in _refreshers.toList()) refresh()]);

  /// Makes [refresh] call [refresher].
  @internal
  void attach(Future<void> Function() refresher) => _refreshers.add(refresher);

  /// Makes [refresh] stop calling [refresher].
  @internal
  void detach(Future<void> Function() refresher) =>
      _refreshers.remove(refresher);
}
