import 'package:example/orders_api.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

/// A real case: a table of orders with search, page sizes and actions.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage>
    with AutomaticKeepAliveClientMixin {
  final _api = OrdersApi();
  final _controller = NumberPaginatedController();
  // They keep the text and the page when the device is rotated.
  final _searchKey = GlobalKey();
  final _ordersKey = GlobalKey();
  String _search = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _ship(Order order) async {
    await _api.ship(order);
    // The user stays on the same page.
    if (mounted) await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final search = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        key: _searchKey,
        decoration: const InputDecoration(
          labelText: 'Search by customer',
          border: OutlineInputBorder(),
        ),
        onChanged: (text) => setState(() => _search = text),
      ),
    );

    return Center(
      child: ConstrainedBox(
        // Rows are hard to follow when they are too wide.
        constraints: const BoxConstraints(maxWidth: 1000),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // On a phone in landscape, everything scrolls together.
            if (constraints.maxHeight < 400) {
              return SingleChildScrollView(
                child: Column(children: [search, _buildOrders()]),
              );
            }
            return Column(
              children: [search, Expanded(child: _buildOrders(scrolls: true))],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrders({bool scrolls = false}) => NumberPaginated<Order>.custom(
    key: _ordersKey,
    source: PageSource.pages(
      (page, limit) => _api.orders(page, limit, _search),
      refreshKey: _search,
      cachedPages: 5,
    ),
    limit: 10,
    // On the web, ?page=3 opens the third page.
    initialPage: _pageFromUrl(),
    paginatorController: _controller,
    paginatorOptions: const PaginatorOptions(
      pageSizes: [10, 25, 50],
      showRange: true,
      maxWidth: 720,
    ),
    onEmpty: () => const Center(child: Text('No orders found')),
    onError:
        (error, retry) => Center(
          child: TextButton(onPressed: retry, child: const Text('Try again')),
        ),
    builder: (context, state) {
      final orders = _Orders(state.items, _ship);
      return scrolls ? SingleChildScrollView(child: orders) : orders;
    },
  );

  int _pageFromUrl() {
    final page = int.tryParse(Uri.base.queryParameters['page'] ?? '') ?? 1;
    return page < 1 ? 0 : page - 1;
  }
}

/// Shows a table if there is enough space, or a list otherwise.
class _Orders extends StatelessWidget {
  const _Orders(this.orders, this.onShip);

  final List<Order> orders;
  final void Function(Order order) onShip;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      return constraints.maxWidth < 560 * textScale
          ? _buildList()
          : _buildTable();
    },
  );

  Widget _buildStatus(Order order) =>
      order.isShipped
          ? const Text('Shipped')
          : TextButton(
            onPressed: () => onShip(order),
            child: const Text('Ship'),
          );

  Widget _buildList() => Column(
    children: [
      for (final order in orders)
        ListTile(
          title: Text(order.customer),
          subtitle: Text('#${order.id}, ${order.total} USD'),
          trailing: _buildStatus(order),
        ),
    ],
  );

  Widget _buildTable() => SizedBox(
    width: double.infinity,
    child: DataTable(
      // Rows grow with the size of the text.
      dataRowMaxHeight: double.infinity,
      columns: const [
        DataColumn(label: Text('Order')),
        DataColumn(label: Text('Customer')),
        DataColumn(label: Text('Total'), numeric: true),
        DataColumn(label: Text('Status')),
      ],
      rows: [
        for (final order in orders)
          DataRow(
            cells: [
              DataCell(Text('#${order.id}')),
              DataCell(Text(order.customer)),
              DataCell(Text('${order.total} USD')),
              DataCell(_buildStatus(order)),
            ],
          ),
      ],
    ),
  );
}
