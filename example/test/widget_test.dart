import 'package:example/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets the simulated server answer.
Future<void> wait(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  testWidgets('shipping an order keeps the current page', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('1–10 of 340'), findsOneWidget);

    await tester.tap(find.text('2'));
    await wait(tester);
    expect(find.text('#1010'), findsOneWidget);

    final pending = find.text('Ship').evaluate().length;
    await tester.tap(find.text('Ship').first);
    await wait(tester);
    expect(find.text('11–20 of 340'), findsOneWidget);
    expect(find.text('Ship'), findsNWidgets(pending - 1));
  });

  testWidgets('moves between pages of the local list', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('List Local'));
    await tester.pumpAndSettle();
    expect(find.text('Local item 0'), findsOneWidget);

    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.text('Local item 5'), findsOneWidget);
    expect(find.text('Local item 0'), findsNothing);
  });

  testWidgets('the orders fit in any screen, and survive a rotation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final textScale in [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in const [
        Size(320, 568),
        Size(568, 320),
        Size(768, 1024),
        Size(1024, 768),
        Size(1920, 1080),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(MyApp(key: ValueKey((textScale, size))));
        await wait(tester);
        expect(tester.takeException(), isNull, reason: '$size x$textScale');
        expect(find.text('Ana Torres'), findsWidgets);

        tester.view.physicalSize = size.flipped;
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size rotated');
        expect(find.text('Ana Torres'), findsWidgets);
      }
    }
  });
}
