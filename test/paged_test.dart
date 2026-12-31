import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

import 'helpers.dart';

/// A server with [total] items.
class Server {
  Server(this.total);
  int total;
  bool fails = false;
  final requests = <(int, int)>[];

  Future<PageResult<String>> fetch(int page, int limit) async {
    requests.add((page, limit));
    if (fails) throw const FormatException('offline');
    final all = List.generate(total, (i) => 'item $i');
    return PageResult(
      items: all.skip(page * limit).take(limit).toList(),
      totalItems: total,
    );
  }
}

void main() {
  testWidgets('fetches only the page that is shown', (tester) async {
    for (final build in [
      NumberPaginated<String>.listViewPaged,
      NumberPaginated<String>.gridViewPaged,
    ]) {
      final server = Server(5);
      final pages = <int>[];
      await tester.pumpWidget(
        app(
          build(
            key: UniqueKey(),
            properties: PagedProperties(
              fetchPage: server.fetch,
              limit: 2,
              onPageChanged: pages.add,
              itemBuilder: (_, __, String item) => Text(item),
            ),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await settle(tester);
      expect(find.text('item 0'), findsOneWidget);
      expect(page(3), findsOneWidget);
      expect(page(4), findsNothing);

      await tester.tap(page(3));
      await settle(tester);
      expect(find.text('item 4'), findsOneWidget);
      expect(server.requests, [(0, 2), (2, 2)]);
      expect(pages, [0, 2]);
    }
  });

  testWidgets('parent rebuilds do not fetch, refreshKey and limit do', (
    tester,
  ) async {
    final server = Server(12);
    final pages = <int>[];
    var search = '';
    var limit = 2;
    await tester.pumpWidget(
      app(
        Host(
          builder:
              (_, rebuild) => NumberPaginated<String>.listViewPaged(
                properties: PagedProperties(
                  fetchPage: (page, limit) => server.fetch(page, limit),
                  limit: limit,
                  refreshKey: search,
                  onPageChanged: (page) {
                    pages.add(page);
                    rebuild();
                  },
                  itemBuilder: (_, __, item) => Text(item),
                ),
              ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(page(3));
    await settle(tester);
    host(tester).rebuild();
    await settle(tester);
    expect(server.requests, [(0, 2), (2, 2)]);
    expect(find.text('item 4'), findsOneWidget);

    search = 'query';
    host(tester).rebuild();
    await settle(tester);
    expect(server.requests.last, (0, 2));
    expect(find.text('item 0'), findsOneWidget);
    expect(pages, [0, 2, 0]);

    limit = 4;
    host(tester).rebuild();
    await settle(tester);
    expect(server.requests.skip(3), [(0, 4)]);
    expect(find.text('item 3'), findsOneWidget);
  });

  testWidgets('offers a retry and keeps the paginator on errors', (
    tester,
  ) async {
    final server = Server(6)..fails = true;
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listViewPaged(
          properties: PagedProperties(
            fetchPage: server.fetch,
            limit: 2,
            onError:
                (error, retry) => TextButton(
                  onPressed: retry,
                  child: Text('retry ${error.runtimeType}'),
                ),
            itemBuilder: (_, __, item) => Text(item),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.byType(NumberPaginator), findsNothing);
    server.fails = false;
    await tester.tap(find.text('retry FormatException'));
    await settle(tester);
    expect(find.text('item 0'), findsOneWidget);

    server.fails = true;
    await tester.tap(page(2));
    await settle(tester);
    expect(find.byType(NumberPaginator), findsOneWidget);
    server.fails = false;
    await tester.tap(find.text('retry FormatException'));
    await settle(tester);
    expect(find.text('item 2'), findsOneWidget);
    expect(server.requests.last, (1, 2));
  });

  testWidgets('shows the last page requested, whatever arrives last', (
    tester,
  ) async {
    final responses = <int, Completer<void>>{1: Completer(), 2: Completer()};
    final server = Server(6);
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listViewPaged(
          properties: PagedProperties(
            fetchPage: (page, limit) async {
              await responses[page]?.future;
              return server.fetch(page, limit);
            },
            limit: 2,
            itemBuilder: (_, __, item) => Text(item),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(page(2));
    await tester.pump();
    await tester.tap(page(3));
    await tester.pump();
    responses[2]!.complete();
    await settle(tester);
    responses[1]!.complete();
    await settle(tester);
    expect(find.text('item 4'), findsOneWidget);
    expect(find.text('item 2'), findsNothing);
  });

  testWidgets('goes back when the requested page no longer exists', (
    tester,
  ) async {
    final server = Server(6);
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listViewPaged(
          properties: PagedProperties(
            fetchPage: server.fetch,
            limit: 2,
            onEmpty: () => const Text('nothing here'),
            itemBuilder: (_, __, item) => Text(item),
          ),
        ),
      ),
    );
    await settle(tester);
    server.total = 3;
    await tester.tap(page(3));
    await settle(tester);
    expect(find.text('item 2'), findsOneWidget);
    expect(page(3), findsNothing);

    server.total = 0;
    await tester.tap(page(1));
    await settle(tester);
    expect(find.text('nothing here'), findsOneWidget);
    expect(find.byType(NumberPaginator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('can switch between kinds of data source', (tester) async {
    var paged = true;
    await tester.pumpWidget(
      app(
        Host(
          builder:
              (_, __) =>
                  paged
                      ? NumberPaginated<String>.listViewPaged(
                        properties: PagedProperties(
                          fetchPage: (_, __) => Completer<Never>().future,
                          limit: 2,
                          itemBuilder: (_, __, item) => Text(item),
                        ),
                      )
                      : NumberPaginated<String>.listView(
                        properties: NumberPaginatedProps(
                          data: [],
                          limit: 2,
                          onEmpty: () => const Text('nothing here'),
                          itemBuilder: (_, __, item) => Text(item),
                        ),
                      ),
        ),
      ),
    );
    await settle(tester);
    paged = false;
    host(tester).rebuild();
    await settle(tester);
    expect(find.text('nothing here'), findsOneWidget);
  });
}
