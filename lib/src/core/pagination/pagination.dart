import 'package:flutter/foundation.dart';

/// Where a paginated widget gets its items from.
///
/// To support a new kind of data, implement this class together with its
/// [Pagination]. The widgets do not depend on any particular implementation.
abstract class DataSource<T> {
  /// Lets subclasses be constant.
  const DataSource();

  /// Creates the object that paginates this kind of data.
  Pagination<T> createPagination(int limit, ValueChanged<int> onPageChanged);
}

/// Holds the current page and decides when its items are loaded.
///
/// It knows nothing about widgets, which listen to it to show its state.
abstract class Pagination<T> extends ChangeNotifier {
  /// Creates a pagination with nothing loaded yet.
  Pagination(this.limit, this.onPageChanged);

  /// Number of items per page.
  @protected
  int limit;

  /// Called with the zero-based page after listeners are notified.
  @protected
  final ValueChanged<int> onPageChanged;

  /// The items of the current page.
  List<T> get items => _items;
  List<T> _items = const [];

  /// The current page, starting at zero.
  int get currentPage => _currentPage;
  int _currentPage = 0;

  /// How many pages there are, or zero while it is unknown.
  int get totalPages => _totalPages;
  int _totalPages = 0;

  /// Whether the items are being loaded.
  bool get isLoading => _isLoading;
  bool _isLoading = true;

  /// Why the last load failed, if it did.
  Object? get error => _error;
  Object? _error;

  /// Whether [items] are up to date.
  bool get isReady => !isLoading && error == null;

  /// Whether the user can move to another page now.
  bool get canChangePage => isReady && totalPages > 0;

  int _loadId = 0;
  bool _isDisposed = false;

  /// Starts loading.
  ///
  /// It is called while building, so listeners must be notified later. When
  /// [showNow] is true, items already in memory can be available right away.
  void start({required bool showNow});

  /// Adopts the configuration of a rebuilt widget.
  ///
  /// It is called while building, so listeners must be notified later.
  /// [afterPageChange] tells if the rebuild can come from [onPageChanged].
  void update(
    covariant DataSource<T> source,
    int limit, {
    required bool afterPageChange,
  });

  /// Moves to [page], or to the closest one that exists.
  void goToPage(int page);

  /// Tries again after an error.
  void retry() {}

  /// Returns the closest page to [page] that exists.
  int clampPage(int page) =>
      totalPages <= 0 ? 0 : page.clamp(0, totalPages - 1);

  /// Changes only the given values. Any change clears the previous error.
  @protected
  void setState({
    List<T>? items,
    int? currentPage,
    int? totalPages,
    bool? isLoading,
    Object? error,
  }) {
    _items = items ?? _items;
    _currentPage = currentPage ?? _currentPage;
    _totalPages = totalPages ?? _totalPages;
    _isLoading = isLoading ?? _isLoading;
    _error = error;
  }

  /// Runs [load] and returns its result, or null if it failed or if it is no
  /// longer needed because another load started.
  @protected
  Future<R?> runLoad<R extends Object>(Future<R> Function() load) async {
    final id = ++_loadId;
    try {
      final result = await load();
      return _isDisposed || id != _loadId ? null : result;
    } catch (error) {
      if (!_isDisposed && id == _loadId) {
        setState(isLoading: false, error: error);
        notifyListeners();
      }
      return null;
    }
  }

  /// Runs [action] once the current build is over, unless disposed by then.
  @protected
  void afterBuild(VoidCallback action) => Future.microtask(() {
    if (!_isDisposed) action();
  });

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
