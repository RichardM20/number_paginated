import 'package:number_paginated_list/number_paginated_list.dart';

/// A server with [total] items.
class Server {
  Server(this.total);
  int total;
  bool fails = false;

  /// Added to each item, to tell responses apart.
  String version = '';
  Duration delay = Duration.zero;
  final requests = <(int, int)>[];

  Future<List<String>> _items(int page, int limit) async {
    requests.add((page, limit));
    final names = List.generate(total, (i) => 'item $i$version');
    final failed = fails;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failed) throw const FormatException('offline');
    return names.skip(page * limit).take(limit).toList();
  }

  Future<PageResult<String>> fetch(int page, int limit) async =>
      PageResult(items: await _items(page, limit), totalItems: total);

  Future<PageResult<String>> fetchWithoutTotal(int page, int limit) async =>
      PageResult.withoutTotal(
        items: await _items(page, limit),
        hasMore: (page + 1) * limit < total,
      );
}
