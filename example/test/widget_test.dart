import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('moves between pages of the local list', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    expect(find.text('Local item 0'), findsOneWidget);

    await tester.tap(find.text('2'));
    await tester.pump();
    expect(find.text('Local item 5'), findsOneWidget);
    expect(find.text('Local item 0'), findsNothing);
  });
}
