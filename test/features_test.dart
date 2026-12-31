// Covers what was added in 1.2.0.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

import 'helpers.dart';
import 'server.dart';

final items = List.generate(12, (i) => 'item $i');

Widget paged(
  Server server, {
  bool keepItems = true,
  int cachedPages = 0,
  bool prefetch = false,
  int initialPage = 0,
  bool withTotal = true,
  Widget Function(BuildContext, Widget)? reloadingBuilder,
  NumberPaginatorController? controller,
  PaginatorOptions options = const PaginatorOptions(),
  void Function(int)? onPageChanged,
}) => app(
  NumberPaginated<String>.listViewPaged(
    properties: PagedProperties(
      fetchPage: withTotal ? server.fetch : server.fetchWithoutTotal,
      limit: 2,
      keepItemsWhileLoading: keepItems,
      cachedPages: cachedPages,
      prefetchNextPage: prefetch,
      initialPage: initialPage,
      reloadingBuilder: reloadingBuilder,
      paginatorController: controller,
      paginatorOptions: options,
      onPageChanged: onPageChanged,
      onLoading: () => const Text('loading'),
      onError:
          (_, retry) =>
              TextButton(onPressed: retry, child: const Text('retry')),
      itemBuilder: (_, __, item) => Text(item),
    ),
  ),
);

void main() {
  group('while another page loads', () {
    testWidgets('the previous items stay, dimmed', (tester) async {
      final server = Server(6)..delay = const Duration(milliseconds: 300);
      await tester.pumpWidget(paged(server));
      expect(find.text('loading'), findsOneWidget);
      await settle(tester);

      await tester.tap(page(2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('loading'), findsNothing);
      expect(find.text('item 0'), findsOneWidget);
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.text('item 0'),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        0.5,
      );
      await settle(tester);
      expect(find.text('item 0'), findsNothing);
      expect(find.text('item 2'), findsOneWidget);
    });

    testWidgets('the dimming can be replaced or turned off', (tester) async {
      final server = Server(6)..delay = const Duration(milliseconds: 300);
      await tester.pumpWidget(
        paged(
          server,
          reloadingBuilder:
              (_, child) => Column(
                children: [const Text('updating'), Expanded(child: child)],
              ),
        ),
      );
      await settle(tester);
      expect(find.text('updating'), findsNothing);
      await tester.tap(page(2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('updating'), findsOneWidget);
      expect(find.text('item 0'), findsOneWidget);
      await settle(tester);

      await tester.pumpWidget(paged(server, keepItems: false));
      await settle(tester);
      await tester.tap(page(3));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('loading'), findsOneWidget);
      await settle(tester);
    });

    testWidgets('an error replaces the items, and retry works', (tester) async {
      final server = Server(6);
      await tester.pumpWidget(paged(server));
      await settle(tester);
      server.fails = true;
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('item 0'), findsNothing);
      server.fails = false;
      await tester.tap(find.text('retry'));
      await settle(tester);
      expect(find.text('item 2'), findsOneWidget);
    });
  });

  group('cache', () {
    testWidgets('going back does not fetch, up to its size', (tester) async {
      final server = Server(8);
      await tester.pumpWidget(paged(server, cachedPages: 1));
      await settle(tester);
      for (final number in [2, 1, 2, 3]) {
        await tester.tap(page(number));
        await settle(tester);
      }
      expect(server.requests, [(0, 2), (1, 2), (2, 2)]);
      expect(find.text('item 4'), findsOneWidget);

      await tester.tap(page(1));
      await settle(tester);
      expect(server.requests.last, (0, 2));
      expect(find.text('item 0'), findsOneWidget);
    });

    testWidgets('a cached page wins over a slower load', (tester) async {
      final server = Server(6);
      await tester.pumpWidget(paged(server, cachedPages: 5));
      await settle(tester);
      server.delay = const Duration(milliseconds: 300);
      await tester.tap(page(2));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(page(1));
      await settle(tester);
      expect(find.text('item 0'), findsOneWidget);
      expect(find.byType(Opacity), findsNothing);
    });

    testWidgets('the next page is fetched in advance', (tester) async {
      final server = Server(6);
      await tester.pumpWidget(paged(server, prefetch: true));
      await settle(tester);
      expect(server.requests, [(0, 2), (1, 2)]);
      await tester.tap(page(2));
      await tester.pump();
      expect(find.text('item 2'), findsOneWidget);
      await settle(tester);
      expect(server.requests, [(0, 2), (1, 2), (2, 2)]);
      await tester.tap(page(3));
      await settle(tester);
      expect(server.requests, hasLength(3));
    });

    testWidgets('a page on its way is not asked for twice', (tester) async {
      final server = Server(6)..delay = const Duration(milliseconds: 300);
      await tester.pumpWidget(paged(server, prefetch: true));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('item 2'), findsOneWidget);
      expect(server.requests, [(0, 2), (1, 2), (2, 2)]);
      await settle(tester);
    });

    testWidgets('a failure in advance is silent', (tester) async {
      final server = Server(6);
      var isDown = true;
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listViewPaged(
            properties: PagedProperties(
              fetchPage: (page, limit) {
                if (page > 0 && isDown) throw StateError('synchronous');
                return server.fetch(page, limit);
              },
              limit: 2,
              prefetchNextPage: true,
              itemBuilder: (_, __, item) => Text(item),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('item 0'), findsOneWidget);
      isDown = false;
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('item 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('refresh', () {
    testWidgets('stays on the page and ignores the cache', (tester) async {
      final controller = NumberPaginatedController();
      addTearDown(controller.dispose);
      final server = Server(6);
      final pages = <int>[];
      await tester.pumpWidget(
        paged(
          server,
          controller: controller,
          cachedPages: 5,
          onPageChanged: pages.add,
        ),
      );
      await settle(tester);
      await tester.tap(page(2));
      await settle(tester);

      server.version = ' edited';
      var isDone = false;
      unawaited(controller.refresh().then((_) => isDone = true));
      await tester.pump();
      await settle(tester);
      expect(isDone, isTrue);
      expect(find.text('item 2 edited'), findsOneWidget);
      expect(controller.currentPage, 1);
      expect(pages, [0, 1]);

      await tester.tap(page(1));
      await settle(tester);
      expect(find.text('item 0 edited'), findsOneWidget);
    });

    testWidgets('works with local data and with data fetched at once', (
      tester,
    ) async {
      final controller = NumberPaginatedController();
      addTearDown(controller.dispose);
      final data = List.of(items);
      for (final source in [
        PageSource.items(data),
        PageSource.all(() async => data),
      ]) {
        await tester.pumpWidget(
          app(
            NumberPaginated<String>.custom(
              key: UniqueKey(),
              source: source,
              limit: 2,
              paginatorController: controller,
              builder:
                  (_, state) =>
                      Wrap(children: [for (final i in state.items) Text(i)]),
            ),
          ),
        );
        await settle(tester);
        controller.navigateToPage(1);
        await settle(tester);
        data[2] = 'changed';
        unawaited(controller.refresh());
        await settle(tester);
        expect(find.text('changed'), findsOneWidget);
        expect(controller.currentPage, 1);
        data[2] = 'item 2';
      }
      // The widget is gone, so there is nothing to refresh.
      await tester.pumpWidget(const SizedBox());
      await controller.refresh();
    });
  });

  group('initialPage', () {
    testWidgets('is the first page shown, for every source', (tester) async {
      final server = Server(12);
      for (final source in <PageSource<String>>[
        PageSource.items(items),
        PageSource.all(() async => items),
        PageSource.pages(server.fetch),
      ]) {
        final pages = <int>[];
        await tester.pumpWidget(
          app(
            NumberPaginated<String>.custom(
              key: UniqueKey(),
              source: source,
              limit: 2,
              initialPage: 2,
              onPageChanged: pages.add,
              builder: (_, state) => Text(state.items.join(',')),
            ),
          ),
        );
        await settle(tester);
        expect(find.text('item 4,item 5'), findsOneWidget);
        expect(pages, [2]);
        await tester.tap(page(1));
        await settle(tester);
        expect(find.text('item 0,item 1'), findsOneWidget);
      }
      expect(server.requests, [(2, 2), (0, 2)]);
    });

    testWidgets('goes to the last page when it does not exist', (tester) async {
      await tester.pumpWidget(paged(Server(6), initialPage: 40));
      await settle(tester);
      expect(find.text('item 4'), findsOneWidget);
    });

    testWidgets('survives a custom paginator without its own', (tester) async {
      final controller = NumberPaginatorController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listView(
            properties: NumberPaginatedProps(
              data: items,
              limit: 2,
              initialPage: 2,
              paginatorController: controller,
              paginatorBuilder:
                  (_, __, total, ___) => NumberPaginator(
                    numberPages: total,
                    controller: controller,
                  ),
              itemBuilder: (_, __, item) => Text(item),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('item 4'), findsOneWidget);
      expect(controller.currentPage, 2);
    });
  });

  group('without a total', () {
    testWidgets('pages appear as the user moves on', (tester) async {
      await tester.pumpWidget(
        paged(
          Server(5),
          withTotal: false,
          options: const PaginatorOptions(showRange: true),
        ),
      );
      await settle(tester);
      expect(page(2), findsOneWidget);
      expect(page(3), findsNothing);
      expect(find.text('1–2'), findsOneWidget);
      await tester.tap(page(2));
      await settle(tester);
      await tester.tap(page(3));
      await settle(tester);
      expect(find.text('5–5'), findsOneWidget);
      expect(page(4), findsNothing);
      await tester.tap(page(1));
      await settle(tester);
      expect(page(3), findsOneWidget);
    });

    testWidgets('missing pages lead to one that exists', (tester) async {
      final server = Server(5);
      await tester.pumpWidget(paged(server, withTotal: false, initialPage: 9));
      await settle(tester);
      expect(find.text('item 0'), findsOneWidget);
      expect(server.requests, [(9, 2), (0, 2)]);

      server.total = 2;
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('item 0'), findsOneWidget);
      expect(page(2), findsNothing);
    });
  });

  group('paginator options', () {
    testWidgets('the user can change the page size', (tester) async {
      final sizes = <int>[];
      final server = Server(12);
      for (final source in <PageSource<String>>[
        PageSource.items(items),
        PageSource.all(() async => items),
        PageSource.pages(server.fetch),
      ]) {
        sizes.clear();
        await tester.pumpWidget(
          app(
            Host(
              key: UniqueKey(),
              builder:
                  (_, rebuild) => NumberPaginated<String>.custom(
                    source: source,
                    limit: 2,
                    paginatorOptions: PaginatorOptions(
                      pageSizes: const [4, 10],
                      showRange: true,
                      onPageSizeChanged: (size) {
                        sizes.add(size);
                        rebuild();
                      },
                    ),
                    builder: (_, state) => Text(state.items.join(',')),
                  ),
            ),
          ),
        );
        await settle(tester);
        expect(find.text('1–2 of 12'), findsOneWidget);
        await tester.tap(page(3));
        await settle(tester);
        await tester.tap(find.byType(DropdownButton<int>));
        await settle(tester);
        await tester.tap(find.text('10').last);
        await settle(tester);
        expect(find.text('1–10 of 12'), findsOneWidget);
        expect(sizes, [10]);
        host(tester).rebuild();
        await settle(tester);
        expect(find.text('1–10 of 12'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      expect(server.requests, [(0, 2), (2, 2), (0, 10)]);
    });

    testWidgets('the paginator goes where it is told', (tester) async {
      for (final (position, count) in [
        (PaginatorPosition.top, 1),
        (PaginatorPosition.bottom, 1),
        (PaginatorPosition.both, 2),
        (PaginatorPosition.hidden, 0),
      ]) {
        await tester.pumpWidget(
          app(
            NumberPaginated<String>.listView(
              key: UniqueKey(),
              properties: NumberPaginatedProps(
                data: items,
                limit: 2,
                paginatorOptions: PaginatorOptions(position: position),
                itemBuilder: (_, __, item) => Text(item),
              ),
            ),
          ),
        );
        await settle(tester);
        expect(find.byType(NumberPaginator), findsNWidgets(count));
        expect(tester.takeException(), isNull);
        if (count == 0) continue;
        final bar = tester.getCenter(find.byType(NumberPaginator).first).dy;
        final item = tester.getCenter(find.text('item 0')).dy;
        expect(bar > item, position == PaginatorPosition.bottom);
        await tester.tap(page(2).first);
        await settle(tester);
        expect(find.text('item 2'), findsOneWidget);
      }
    });

    testWidgets('its texts and selector can be replaced', (tester) async {
      await tester.pumpWidget(
        paged(
          Server(6),
          options: PaginatorOptions(
            rangeBuilder:
                (_, range) =>
                    Text('${range.first} a ${range.last} de ${range.total}'),
            pageSizeBuilder:
                (_, limit, onChanged) => TextButton(
                  onPressed: () => onChanged(3),
                  child: Text('de $limit en $limit'),
                ),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('1 a 2 de 6'), findsOneWidget);
      await tester.tap(find.text('de 2 en 2'));
      await settle(tester);
      expect(find.text('1 a 3 de 6'), findsOneWidget);
      expect(find.text('de 3 en 3'), findsOneWidget);
    });
  });

  group('layouts', () {
    testWidgets('custom draws a table that controls the page', (tester) async {
      final server = Server(6)..delay = const Duration(milliseconds: 300);
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.custom(
            source: PageSource.pages(server.fetch),
            limit: 2,
            paginatorOptions: const PaginatorOptions(
              position: PaginatorPosition.hidden,
            ),
            builder:
                (_, state) => Column(
                  children: [
                    if (state.isLoading) const LinearProgressIndicator(),
                    DataTable(
                      columns: const [DataColumn(label: Text('Name'))],
                      rows: [
                        for (final item in state.items)
                          DataRow(cells: [DataCell(Text(item))]),
                      ],
                    ),
                    TextButton(
                      onPressed: () => state.goToPage(state.page + 1),
                      child: Text('${state.page + 1}/${state.totalPages}'),
                    ),
                  ],
                ),
          ),
        ),
      );
      await settle(tester);
      expect(find.byType(DataTable), findsOneWidget);
      await tester.tap(find.text('1/3'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await settle(tester);
      expect(find.text('item 2'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
    });

    testWidgets('lists and grids fit inside another scrollable', (
      tester,
    ) async {
      for (final build in [
        NumberPaginated<String>.listView,
        NumberPaginated<String>.gridView,
      ]) {
        await tester.pumpWidget(
          app(
            SingleChildScrollView(
              key: UniqueKey(),
              child: Column(
                children: [
                  const SizedBox(height: 300, child: Text('header')),
                  build(
                    properties: NumberPaginatedProps(
                      data: items,
                      limit: 4,
                      shrinkWrap: true,
                      itemBuilder:
                          (_, __, item) =>
                              SizedBox(height: 150, child: Text(item)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await settle(tester);
        expect(tester.takeException(), isNull);
        final before = tester.getTopLeft(find.text('item 0')).dy;
        await tester.drag(find.text('item 0'), const Offset(0, -200));
        await settle(tester);
        expect(tester.getTopLeft(find.text('item 0')).dy, before - 200);
        await tester.scrollUntilVisible(
          page(2),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(page(2));
        await settle(tester);
        expect(find.text('item 4'), findsOneWidget);
      }
    });

    testWidgets('paged lists load and fail inside another scrollable', (
      tester,
    ) async {
      final server = Server(6)..fails = true;
      await tester.pumpWidget(
        app(
          SingleChildScrollView(
            child: NumberPaginated<String>.listViewPaged(
              properties: PagedProperties(
                fetchPage: server.fetch,
                limit: 2,
                shrinkWrap: true,
                itemBuilder: (_, __, item) => Text(item),
                onError:
                    (_, retry) => TextButton(
                      onPressed: retry,
                      child: const Text('retry'),
                    ),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      server.fails = false;
      await tester.tap(find.text('retry'));
      await settle(tester);
      server.fails = true;
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('retry'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('slivers go through every state', (tester) async {
      Widget box(int index, String item) =>
          SizedBox(height: 40, child: Text(item));
      const grid = SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2);
      const options = PaginatorOptions(position: PaginatorPosition.both);
      for (final build in <Widget Function(PageSource<String>)>[
        (source) => SliverNumberPaginated.list(
          source: source,
          limit: 2,
          paginatorOptions: options,
          onEmpty: () => const Text('empty'),
          itemBuilder: (_, index, item) => box(index, item),
        ),
        (source) => SliverNumberPaginated.list(
          source: source,
          limit: 2,
          onEmpty: () => const Text('empty'),
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (_, index, item) => box(index, item),
        ),
        (source) => SliverNumberPaginated.grid(
          source: source,
          limit: 2,
          gridDelegate: grid,
          onEmpty: () => const Text('empty'),
          itemBuilder: (_, index, item) => box(index, item),
        ),
        (source) => SliverNumberPaginated.custom(
          source: source,
          limit: 2,
          onEmpty: () => const Text('empty'),
          builder:
              (_, state) =>
                  SliverToBoxAdapter(child: Text(state.items.join('\n'))),
        ),
      ]) {
        final server =
            Server(6)
              ..fails = true
              ..delay = const Duration(milliseconds: 300);
        final controller = GlobalKey();
        Widget view() => app(
          CustomScrollView(
            key: controller,
            slivers: [
              const SliverToBoxAdapter(child: Text('header')),
              build(PageSource.pages(server.fetch, refreshKey: server.total)),
            ],
          ),
        );
        await tester.pumpWidget(view());
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await settle(tester);
        expect(find.textContaining('offline'), findsOneWidget);

        server
          ..fails = false
          ..total = 8;
        await tester.pumpWidget(view());
        await settle(tester);
        expect(find.textContaining('item 0'), findsOneWidget);
        await tester.tap(page(2).first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.textContaining('item 0'), findsOneWidget);
        await settle(tester);
        expect(find.textContaining('item 2'), findsOneWidget);

        server.total = 0;
        await tester.pumpWidget(view());
        await settle(tester);
        expect(find.text('empty'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('dimmed items keep their state and scroll position', (
    tester,
  ) async {
    final controller = NumberPaginatedController();
    addTearDown(controller.dispose);
    final server = Server(200);
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listViewPaged(
          properties: PagedProperties(
            fetchPage: server.fetch,
            limit: 100,
            paginatorController: controller,
            itemBuilder:
                (_, __, item) => SizedBox(height: 50, child: Text(item)),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await settle(tester);
    double offset() =>
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels;
    final before = offset();
    expect(before, greaterThan(500));
    unawaited(controller.refresh());
    await settle(tester);
    expect(offset(), before);
  });
}
