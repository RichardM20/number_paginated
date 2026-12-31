import 'package:number_paginated_list/number_paginated_list.dart';

class Order {
  const Order(this.id, this.customer, this.total, {this.isShipped = false});

  final int id;
  final String customer;
  final int total;
  final bool isShipped;
}

/// Stands in for a server, so that the example works offline.
class OrdersApi {
  static const _customers = [
    'Ana Torres',
    'Luis Vega',
    'Marta Gil',
    'Noah Kim',
    'Sara Moreno',
    'Tom Baker',
    'Yuki Sato',
  ];

  final _orders = [
    for (var i = 0; i < 340; i++)
      Order(
        1000 + i,
        _customers[i * 3 % _customers.length],
        20 + i * 37 % 480,
        isShipped: i % 3 == 0,
      ),
  ];

  /// Returns one page of the orders whose customer matches [search].
  Future<PageResult<Order>> orders(int page, int limit, String search) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final text = search.toLowerCase();
    final matches =
        _orders.where((o) => o.customer.toLowerCase().contains(text)).toList();
    return PageResult(
      items: matches.skip(page * limit).take(limit).toList(),
      totalItems: matches.length,
    );
  }

  Future<void> ship(Order order) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _orders.indexWhere((o) => o.id == order.id);
    _orders[index] = Order(
      order.id,
      order.customer,
      order.total,
      isShipped: true,
    );
  }
}
