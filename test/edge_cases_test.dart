// Wrong values, bad timing and answers that do not add up.
import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

import 'helpers.dart';
import 'server.dart';

final items = List.generate(12, (i) => 'item $i');

Widget view(
  PageSource<String> source, {
  int limit = 2,
  int initialPage = 0,
  NumberPaginatorController? controller,
  PaginatorOptions options = const PaginatorOptions(),
  void Function(int)? onPageChanged,
}) => app(
  NumberPaginated<String>.custom(
    source: source,
    limit: limit,
    initialPage: initialPage,
    paginatorController: controller,
    paginatorOptions: options,
    onPageChanged: onPageChanged,
    onLoading: () => const Text('loading'),
    onEmpty: () => const Text('empty'),
    onError:
        (error, retry) => TextButton(onPressed: retry, child: Text('$error')),
    builder: (_, state) => Text(state.items.join(',')),
  ),
);

void main() {
  test('wrong values are rejected with a clear message', () {
    Widget builder(BuildContext _, int __, dynamic ___) => const SizedBox();
    Future<PageResult<String>> fetch(int _, int __) async =>
        const PageResult(items: [], totalItems: 0);

    for (final limit in [0, -1]) {
      for (final create in <void Function()>[
        () => NumberPaginatedProps<String>(
          data: items,
          limit: limit,
          itemBuilder: builder,
        ),
        () => AsyncProperties<String>(
          fetchData: () async => items,
          limit: limit,
          itemBuilder: builder,
        ),
        () => PagedProperties<String>(
          fetchPage: fetch,
          limit: limit,
          itemBuilder: builder,
        ),
        () => view(PageSource.items(items), limit: limit),
      ]) {
        expect(
          create,
          throwsA(
            isA<AssertionError>().having(
              (e) => '${e.message}',
              'message',
              contains('limit'),
            ),
          ),
        );
      }
    }
    expect(
      () => view(PageSource.items(items), initialPage: -1),
      throwsAssertionError,
    );
    expect(
      () => PageSource<String>.pages(fetch, cachedPages: -1),
      throwsAssertionError,
    );
    expect(
      () => PageResult(items: items, totalItems: -1),
      throwsAssertionError,
    );
  });

  testWidgets('a page size of zero or less is ignored', (tester) async {
    late PageState<String> state;
    final sizes = <int>[];
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.custom(
          source: PageSource.items(items),
          limit: 2,
          paginatorOptions: PaginatorOptions(onPageSizeChanged: sizes.add),
          builder: (_, s) {
            state = s;
            return Text(s.items.join(','));
          },
        ),
      ),
    );
    await settle(tester);
    state.changeLimit(0);
    state.changeLimit(-5);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(sizes, isEmpty);
    expect(find.text('item 0,item 1'), findsOneWidget);
    state.changeLimit(3);
    await settle(tester);
    expect(find.text('item 0,item 1,item 2'), findsOneWidget);
  });

  group('after the widget is gone', () {
    testWidgets('answers and failures are ignored', (tester) async {
      for (final fails in [false, true]) {
        final all = Completer<List<String>>();
        final server =
            Server(6)
              ..fails = fails
              ..delay = const Duration(milliseconds: 300);
        for (final source in <PageSource<String>>[
          PageSource.all(() => all.future),
          PageSource.pages(server.fetch, prefetchNextPage: true),
        ]) {
          final pages = <int>[];
          await tester.pumpWidget(view(source, onPageChanged: pages.add));
          await tester.pump();
          await tester.pumpWidget(const SizedBox());
          if (!all.isCompleted) {
            fails ? all.completeError(StateError('late')) : all.complete(items);
          }
          await settle(tester);
          expect(pages, isEmpty);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('a page being fetched in advance is ignored', (tester) async {
      for (final fails in [false, true]) {
        final server = Server(6);
        await tester.pumpWidget(
          view(
            PageSource.pages((page, limit) async {
              if (page == 0) return server.fetch(page, limit);
              await Future<void>.delayed(const Duration(milliseconds: 300));
              if (fails) throw StateError('late');
              return server.fetch(page, limit);
            }, prefetchNextPage: true),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('item 0,item 1'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await settle(tester);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('refresh still completes', (tester) async {
      final controller = NumberPaginatedController();
      addTearDown(controller.dispose);
      final server = Server(6);
      await tester.pumpWidget(
        view(PageSource.pages(server.fetch), controller: controller),
      );
      await settle(tester);
      server.delay = const Duration(milliseconds: 300);
      var isDone = false;
      unawaited(controller.refresh().then((_) => isDone = true));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      expect(isDone, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('refresh', () {
    testWidgets('works during the first load and after an error', (
      tester,
    ) async {
      var fails = false;
      final server = Server(6);
      for (final source in <PageSource<String>>[
        PageSource.all(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          if (fails) throw StateError('down');
          return items;
        }),
        PageSource.pages((page, limit) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          if (fails) throw StateError('down');
          return server.fetch(page, limit);
        }),
      ]) {
        final controller = NumberPaginatedController();
        fails = false;
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: view(source, controller: controller),
          ),
        );
        unawaited(controller.refresh());
        await settle(tester);
        expect(find.text('item 0,item 1'), findsOneWidget);

        controller.navigateToPage(1);
        await settle(tester);
        fails = true;
        unawaited(controller.refresh());
        await settle(tester);
        expect(find.textContaining('down'), findsOneWidget);
        fails = false;
        unawaited(controller.refresh());
        await settle(tester);
        expect(find.text('item 2,item 3'), findsOneWidget);
        expect(controller.currentPage, 1);
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
      }
    });

    testWidgets('leaves a page that no longer exists', (tester) async {
      final data = List.of(items);
      final server = Server(12);
      for (final source in <PageSource<String>>[
        PageSource.items(data),
        PageSource.all(() async => List.of(data)),
        PageSource.pages(server.fetch, cachedPages: 9),
      ]) {
        data
          ..clear()
          ..addAll(items);
        server.total = 12;
        final controller = NumberPaginatedController();
        final pages = <int>[];
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: view(
              source,
              controller: controller,
              onPageChanged: pages.add,
            ),
          ),
        );
        await settle(tester);
        controller.navigateToPage(5);
        await settle(tester);
        data.removeRange(3, 12);
        server.total = 3;
        unawaited(controller.refresh());
        await settle(tester);
        expect(find.text('item 2'), findsOneWidget);
        expect(controller.currentPage, 1);
        expect(pages, [0, 5, 1]);

        data.clear();
        server.total = 0;
        unawaited(controller.refresh());
        await settle(tester);
        expect(find.text('empty'), findsOneWidget);
        expect(controller.currentPage, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
      }
    });
  });

  group('answers that do not add up', () {
    testWidgets('a total larger than the real one', (tester) async {
      await tester.pumpWidget(
        view(
          PageSource.pages(
            (page, limit) async => PageResult(
              items: page == 0 ? ['a', 'b'] : const [],
              totalItems: 10,
            ),
          ),
          options: const PaginatorOptions(showRange: true),
        ),
      );
      await settle(tester);
      await tester.tap(page(4));
      await settle(tester);
      expect(find.text('empty'), findsOneWidget);
      expect(find.textContaining('of 10'), findsNothing);
      await tester.tap(page(1));
      await settle(tester);
      expect(find.text('a,b'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('more items than the page size', (tester) async {
      await tester.pumpWidget(
        view(
          PageSource.pages(
            (_, __) async => PageResult(items: items, totalItems: 12),
          ),
        ),
      );
      await settle(tester);
      expect(find.text(items.join(',')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('any sequence of actions ends on the right page', (tester) async {
    for (var seed = 0; seed < 60; seed++) {
      final random = Random(seed);
      final server = Server(20 + random.nextInt(20));
      final withTotal = random.nextBool();
      final controller = NumberPaginatedController();
      final pages = <int>[];
      late PageState<String> state;
      var search = 0;
      Future<PageResult<String>> fetch(int page, int limit) async {
        await Future<void>.delayed(Duration(milliseconds: random.nextInt(300)));
        if (random.nextInt(8) == 0) throw StateError('unlucky');
        return withTotal
            ? server.fetch(page, limit)
            : server.fetchWithoutTotal(page, limit);
      }

      final cachedPages = random.nextInt(4);
      final prefetch = random.nextBool();
      final keepItems = random.nextBool();
      Widget build() => app(
        NumberPaginated<String>.custom(
          key: ValueKey(seed),
          source: PageSource.pages(
            fetch,
            refreshKey: search,
            cachedPages: cachedPages,
            prefetchNextPage: prefetch,
            keepItemsWhileLoading: keepItems,
          ),
          limit: 3,
          paginatorController: controller,
          onPageChanged: pages.add,
          onError:
              (_, retry) =>
                  TextButton(onPressed: retry, child: const Text('retry')),
          builder: (_, s) {
            state = s;
            return Text(s.items.join(','));
          },
        ),
      );

      await tester.pumpWidget(build());
      for (var i = 0; i < 25; i++) {
        switch (random.nextInt(8)) {
          case 0:
            unawaited(controller.refresh());
          case 1:
            search++;
            await tester.pumpWidget(build());
          case 2:
            controller.prev();
          case 3 || 4:
            controller.next();
          default:
            controller.navigateToPage(random.nextInt(14));
        }
        await tester.pump(Duration(milliseconds: random.nextInt(200)));
      }
      await settle(tester);
      for (var i = 0; i < 40 && find.text('retry').evaluate().isNotEmpty; i++) {
        await tester.tap(find.text('retry'));
        await settle(tester);
      }

      final reason = 'seed $seed';
      expect(tester.takeException(), isNull, reason: reason);
      expect(controller.currentPage, state.page, reason: reason);
      expect(state.isLoading, isFalse, reason: reason);
      expect(pages.last, state.page, reason: reason);
      expect(
        state.items,
        List.generate(
          server.total,
          (i) => 'item $i',
        ).skip(state.page * 3).take(3),
        reason: reason,
      );
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
      controller.dispose();
    }
  });
}
