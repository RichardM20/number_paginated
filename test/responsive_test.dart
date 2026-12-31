// Nothing overflows, from a small phone to a wide desktop.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

import 'helpers.dart';

const sizes = {
  'small phone': Size(320, 568),
  'small phone, landscape': Size(568, 320),
  'phone': Size(390, 844),
  'phone, landscape': Size(844, 390),
  'tablet': Size(768, 1024),
  'tablet, landscape': Size(1024, 768),
  'desktop': Size(1920, 1080),
  'ultrawide': Size(3440, 1440),
};

void main() {
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('fits in a $name', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final data = List.generate(12345, (i) => 'item $i');

      for (final textScale in [1.0, 2.0, 3.0]) {
        for (final direction in TextDirection.values) {
          for (final position in [
            PaginatorPosition.bottom,
            PaginatorPosition.both,
          ]) {
            final options = PaginatorOptions(
              position: position,
              pageSizes: const [10, 25, 50, 1000],
              showRange: true,
            );
            for (final (index, build)
                in [
                  NumberPaginated<String>.listView,
                  NumberPaginated<String>.gridView,
                ].indexed) {
              await tester.pumpWidget(
                MaterialApp(
                  builder:
                      (context, child) => MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: TextScaler.linear(textScale)),
                        child: Directionality(
                          textDirection: direction,
                          child: child!,
                        ),
                      ),
                  home: Scaffold(
                    body: build(
                      key: ValueKey((textScale, direction, position, index)),
                      properties: NumberPaginatedProps(
                        data: data,
                        limit: 10,
                        initialPage: 617,
                        paginatorOptions: options,
                        itemBuilder: (_, __, item) => Text('$item'),
                      ),
                    ),
                  ),
                ),
              );
              await settle(tester);
              expect(page(618), findsWidgets);
              final reason = 'text x$textScale, $direction, $position, $index';
              expect(tester.takeException(), isNull, reason: reason);
              expect(find.text('item 6170'), findsOneWidget, reason: reason);
            }
          }
        }
      }
    });
  }

  testWidgets('large texts do not cut the page numbers', (tester) async {
    for (final (textScale, height) in [(1.0, 48.0), (1.3, 62.4), (3.0, 72.0)]) {
      await tester.pumpWidget(
        MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
          home: Scaffold(
            body: NumberPaginated<int>.listView(
              key: UniqueKey(),
              properties: NumberPaginatedProps(
                data: List.generate(3000, (i) => i),
                limit: 2,
                itemBuilder: (_, __, item) => const SizedBox(),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      final paginator = tester.getSize(find.byType(NumberPaginator));
      expect(paginator.height, closeTo(height, 0.1));
      // In the font of the tests, each digit is as wide as it is tall. Real
      // digits take a bit more than half of that.
      final scale = MediaQuery.textScalerOf(tester.element(page(1500)));
      expect(4 * scale.scale(14) * 0.6, lessThanOrEqualTo(height - 8 + 0.1));
    }
  });

  testWidgets('maxWidth keeps the paginator centered', (tester) async {
    tester.view
      ..physicalSize = const Size(1920, 1080)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final showRange in [false, true]) {
      final options = PaginatorOptions(maxWidth: 600, showRange: showRange);
      for (final child in [
        NumberPaginated<int>.custom(
          source: PageSource.items(List.generate(900, (i) => i)),
          limit: 2,
          paginatorOptions: options,
          builder: (_, __) => const SizedBox(),
        ),
        CustomScrollView(
          slivers: [
            SliverNumberPaginated<int>.custom(
              source: PageSource.items(List.generate(900, (i) => i)),
              limit: 2,
              paginatorOptions: options,
              builder: (_, __) => const SliverToBoxAdapter(),
            ),
          ],
        ),
      ]) {
        await tester.pumpWidget(app(child));
        await settle(tester);
        final box = tester.getRect(find.byType(NumberPaginator));
        expect(box.width, 600);
        expect(box.center.dx, 960);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
