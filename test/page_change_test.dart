// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

import 'helpers.dart';

void main() {
  final items = List.generate(90, (i) => 'item $i');

  testWidgets('each page starts at the top', (tester) async {
    for (final scroll in [null, ScrollController()]) {
      await tester.pumpWidget(
        app(
          NumberPaginated<String>.listView(
            key: UniqueKey(),
            properties: NumberPaginatedProps(
              data: items,
              limit: 30,
              scrollController: scroll,
              itemBuilder:
                  (_, __, item) => SizedBox(height: 60, child: Text(item)),
            ),
          ),
        ),
      );
      await settle(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await settle(tester);
      expect(find.text('item 0'), findsNothing);
      await tester.tap(page(2));
      await settle(tester);
      expect(find.text('item 30'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (scroll != null) expect(scroll.offset, 0);
    }
  });

  testWidgets('items do not inherit state from the previous page', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listView(
          properties: NumberPaginatedProps(
            data: items,
            limit: 1,
            itemBuilder: (_, __, item) => _Selectable(item),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('item 0: false'));
    await tester.pump();
    expect(find.text('item 0: true'), findsOneWidget);
    await tester.tap(page(2));
    await settle(tester);
    expect(find.text('item 1: false'), findsOneWidget);
  });

  testWidgets('shows the error when there is no onError', (tester) async {
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listViewPaged(
          properties: PagedProperties(
            limit: 5,
            fetchPage: (_, __) async => throw const FormatException('bad'),
            itemBuilder: (_, __, item) => Text(item),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('FormatException: bad'), findsOneWidget);
  });

  testWidgets('the page can be changed from onPageChanged', (tester) async {
    final controller = NumberPaginatorController();
    addTearDown(controller.dispose);
    final pages = <int>[];
    await tester.pumpWidget(
      app(
        NumberPaginated<String>.listView(
          properties: NumberPaginatedProps(
            data: items,
            limit: 30,
            paginatorController: controller,
            onPageChanged: (page) {
              pages.add(page);
              if (page == 1) controller.next();
            },
            itemBuilder: (_, __, item) => Text(item),
          ),
        ),
      ),
    );
    await settle(tester);
    controller.next();
    await settle(tester);
    expect(pages, [0, 1, 2]);
    expect(controller.currentPage, 2);
    expect(find.text('item 60'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _Selectable extends StatefulWidget {
  const _Selectable(this.name);
  final String name;
  @override
  State<_Selectable> createState() => _SelectableState();
}

class _SelectableState extends State<_Selectable> {
  bool selected = false;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => selected = true),
    child: Text('${widget.name}: $selected'),
  );
}
