// Covers the API published in 1.0.x. Code written against it must keep
// compiling and working without changes.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

import 'helpers.dart';

final items = List.generate(12, (i) => 'item $i');

void main() {
  group('local data', () {
    testWidgets('paginates lists and grids', (tester) async {
      for (final build in [
        NumberPaginated<String>.listView,
        NumberPaginated<String>.gridView,
      ]) {
        await tester.pumpWidget(
          app(
            build(
              key: UniqueKey(),
              properties: NumberPaginatedProps(
                data: items,
                limit: 2,
                itemBuilder: (_, __, item) => Text(item),
              ),
            ),
          ),
        );
        await settle(tester);
        expect(find.text('item 0'), findsOneWidget);
        expect(find.text('item 2'), findsNothing);

        await tester.tap(page(2));
        await settle(tester);
        expect(find.text('item 2'), findsOneWidget);
        expect(find.text('item 0'), findsNothing);
      }
    });

    testWidgets('has its items on the very first frame', (tester) async {
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listView(
            properties: NumberPaginatedProps(
              data: items,
              limit: 2,
              itemBuilder: (_, __, item) => Text(item),
            ),
          ),
        ),
      );
      expect(find.text('item 0'), findsOneWidget);
    });

    testWidgets('reports each page change once', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listView(
            properties: NumberPaginatedProps(
              data: items,
              limit: 2,
              onPageChanged: pages.add,
              itemBuilder: (_, __, item) => Text(item),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(pages, [0]);
      await tester.tap(page(3));
      await settle(tester);
      expect(pages, [0, 2]);
    });

    testWidgets('keeps the page when the parent rebuilds', (tester) async {
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, __) => NumberPaginated<String>.listView(
                  properties: NumberPaginatedProps(
                    data: List.of(items),
                    limit: 2,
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
      expect(find.text('item 4'), findsOneWidget);
    });

    testWidgets('setState inside onPageChanged keeps the new page', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, rebuild) => NumberPaginated<Object>.listView(
                  properties: NumberPaginatedProps(
                    // New instances, without ==, on every build.
                    data: List.generate(6, (i) => _Model(i)),
                    limit: 2,
                    onPageChanged: (_) {
                      calls++;
                      rebuild();
                    },
                    itemBuilder: (_, __, item) => Text('model ${item.id}'),
                  ),
                ),
          ),
        ),
      );
      await settle(tester);
      expect(calls, 1);
      await tester.tap(page(2));
      await settle(tester);
      expect(calls, 2);
      expect(find.text('model 2'), findsOneWidget);
    });

    testWidgets('new data or a new limit goes back to the first page', (
      tester,
    ) async {
      var data = List.of(items);
      var limit = 2;
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, __) => NumberPaginated<String>.listView(
                  properties: NumberPaginatedProps(
                    data: data,
                    limit: limit,
                    itemBuilder: (_, __, item) => Text(item),
                  ),
                ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(page(3));
      await settle(tester);

      data.insert(0, 'added in place');
      host(tester).rebuild();
      await settle(tester);
      expect(find.text('added in place'), findsOneWidget);

      await tester.tap(page(3));
      await settle(tester);
      limit = 3;
      host(tester).rebuild();
      await settle(tester);
      expect(find.text('added in place'), findsOneWidget);
      expect(find.text('item 1'), findsOneWidget);

      data = ['only'];
      host(tester).rebuild();
      await settle(tester);
      expect(find.text('only'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('supports empty data, before and after having items', (
      tester,
    ) async {
      var data = <String>[];
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, __) => NumberPaginated<String>.listView(
                  properties: NumberPaginatedProps(
                    data: data,
                    limit: 2,
                    itemBuilder: (_, __, item) => Text(item),
                  ),
                ),
          ),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(NumberPaginator), findsNothing);

      data = items;
      host(tester).rebuild();
      await settle(tester);
      expect(find.text('item 0'), findsOneWidget);
      data = [];
      host(tester).rebuild();
      await settle(tester);
      expect(find.text('item 0'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('controller', () {
    Widget list(NumberPaginatorController? controller) => app(
      NumberPaginated<String>.listView(
        properties: NumberPaginatedProps(
          data: items,
          limit: 2,
          paginatorController: controller,
          itemBuilder: (_, __, item) => Text(item),
        ),
      ),
    );

    testWidgets('stays inside the available pages', (tester) async {
      final controller = NumberPaginatorController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(list(controller));
      await settle(tester);
      controller.prev();
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(controller.currentPage, 0);
      controller.navigateToPage(99);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(controller.currentPage, 5);
      expect(find.text('item 10'), findsOneWidget);
    });

    testWidgets('can be replaced', (tester) async {
      final first = NumberPaginatorController();
      final second = NumberPaginatorController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      await tester.pumpWidget(list(first));
      await settle(tester);
      first.navigateToPage(1);
      await settle(tester);

      await tester.pumpWidget(list(second));
      await settle(tester);
      expect(second.currentPage, 1);
      second.navigateToPage(2);
      await settle(tester);
      expect(find.text('item 4'), findsOneWidget);

      await tester.pumpWidget(list(null));
      await settle(tester);
      await tester.tap(page(4));
      await settle(tester);
      expect(find.text('item 6'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('can be reused after the widget is removed', (tester) async {
      final controller = NumberPaginatorController();
      addTearDown(controller.dispose);
      var visible = true;
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, __) => Column(
                  children: [
                    ValueListenableBuilder(
                      valueListenable: controller,
                      builder: (_, page, __) => Text('on page $page'),
                    ),
                    if (visible)
                      Expanded(
                        child: NumberPaginated<String>.listView(
                          properties: NumberPaginatedProps(
                            data: items,
                            limit: 2,
                            paginatorController: controller,
                            itemBuilder: (_, __, item) => Text(item),
                            paginatorBuilder:
                                (_, __, total, onPageChanged) =>
                                    NumberPaginator(
                                      numberPages: total,
                                      controller: controller,
                                      onPageChange: onPageChanged,
                                    ),
                          ),
                        ),
                      ),
                  ],
                ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(page(3));
      await settle(tester);
      for (final value in [false, true]) {
        visible = value;
        host(tester).rebuild();
        await settle(tester);
      }
      expect(find.text('on page 0'), findsOneWidget);
      expect(find.text('item 0'), findsOneWidget);
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('item 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('works with a custom paginator', (tester) async {
      final pages = <int>[];
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listView(
            properties: NumberPaginatedProps(
              data: items,
              limit: 2,
              onPageChanged: pages.add,
              itemBuilder: (_, __, item) => Text(item),
              paginatorBuilder:
                  (_, index, total, onPageChanged) => TextButton(
                    onPressed: () => onPageChanged(index + 1),
                    child: Text('${index + 1} of $total'),
                  ),
            ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('1 of 6'));
      await settle(tester);
      expect(find.text('2 of 6'), findsOneWidget);
      expect(find.text('item 2'), findsOneWidget);
      expect(pages, [0, 1]);
    });
  });

  group('async data', () {
    testWidgets('shows loading, then items, for lists and grids', (
      tester,
    ) async {
      for (final build in [
        NumberPaginated<String>.listViewAsync,
        NumberPaginated<String>.gridViewAsync,
      ]) {
        final response = Completer<List<String>>();
        await tester.pumpWidget(
          app(
            build(
              key: UniqueKey(),
              properties: AsyncProperties(
                fetchData: () => response.future,
                limit: 2,
                onLoading: () => const Text('loading'),
                itemBuilder: (_, __, item) => Text(item),
              ),
            ),
          ),
        );
        expect(find.text('loading'), findsOneWidget);
        response.complete(items);
        await settle(tester);
        expect(find.text('loading'), findsNothing);
        await tester.tap(page(2));
        await settle(tester);
        expect(find.text('item 2'), findsOneWidget);
      }
    });

    testWidgets('passes the error as a String', (tester) async {
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listViewAsync(
            properties: AsyncProperties(
              fetchData: () async => throw const FormatException('bad'),
              limit: 2,
              onError: (String error) => Text('failed: $error'),
              itemBuilder: (_, __, item) => Text(item),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('failed: FormatException: bad'), findsOneWidget);
    });

    testWidgets('totalCount still means a number of pages', (tester) async {
      var total = 0;
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listViewAsync(
            properties: AsyncProperties(
              fetchData: () async => items,
              limit: 2,
              // ignore: deprecated_member_use_from_same_package
              totalCount: 9,
              itemBuilder: (_, __, item) => Text(item),
              paginatorBuilder: (_, __, totalPages, ___) {
                total = totalPages;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      await settle(tester);
      expect(total, 9);
    });

    testWidgets('setState inside onPageChanged does not fetch again', (
      tester,
    ) async {
      var fetches = 0;
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, rebuild) => NumberPaginated<String>.listViewAsync(
                  properties: AsyncProperties(
                    fetchData: () async {
                      fetches++;
                      return items;
                    },
                    limit: 2,
                    onPageChanged: (_) => rebuild(),
                    itemBuilder: (_, __, item) => Text(item),
                  ),
                ),
          ),
        ),
      );
      await settle(tester);
      expect(fetches, 1);
      await tester.tap(page(3));
      await settle(tester);
      expect(fetches, 1);
      expect(find.text('item 4'), findsOneWidget);
    });

    testWidgets('any other parent rebuild still fetches again', (tester) async {
      var prefix = 'a';
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, __) => NumberPaginated<String>.listViewAsync(
                  properties: AsyncProperties(
                    fetchData: () async => List.generate(6, (i) => '$prefix$i'),
                    limit: 2,
                    onPageChanged: (_) {},
                    itemBuilder: (_, __, item) => Text(item),
                  ),
                ),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('a2'), findsOneWidget);
      prefix = 'b';
      host(tester).rebuild();
      await settle(tester);
      expect(find.text('b0'), findsOneWidget);
    });

    testWidgets('ignores a slow response that was superseded', (tester) async {
      final responses = [Completer<List<String>>(), Completer<List<String>>()];
      var fetches = 0;
      await tester.pumpWidget(
        app(
          Host(
            builder:
                (_, __) => NumberPaginated<String>.listViewAsync(
                  properties: AsyncProperties(
                    fetchData: () => responses[fetches++].future,
                    limit: 2,
                    itemBuilder: (_, __, item) => Text(item),
                  ),
                ),
          ),
        ),
      );
      host(tester).rebuild();
      await settle(tester);
      expect(fetches, 2);
      responses[1].complete(['new']);
      await settle(tester);
      responses[0].complete(['old']);
      await settle(tester);
      expect(find.text('new'), findsOneWidget);
      expect(find.text('old'), findsNothing);
    });

    testWidgets('supports an empty response', (tester) async {
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listViewAsync(
            properties: AsyncProperties(
              fetchData: () async => [],
              limit: 2,
              itemBuilder: (_, __, item) => Text(item),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}

class _Model {
  _Model(this.id);
  final int id;
}
