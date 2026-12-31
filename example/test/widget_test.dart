import 'package:example/main.dart';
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
}
