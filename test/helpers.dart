// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_paginated_list/number_paginated_list.dart';

Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

/// Rebuilds its child whenever [rebuild] is called.
class Host extends StatefulWidget {
  const Host({super.key, required this.builder});
  final Widget Function(BuildContext context, VoidCallback rebuild) builder;
  @override
  State<Host> createState() => HostState();
}

class HostState extends State<Host> {
  void rebuild() => setState(() {});
  @override
  Widget build(BuildContext context) => widget.builder(context, rebuild);
}

/// Pumps a bounded number of frames, so rebuild loops fail instead of hanging.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

HostState host(WidgetTester tester) =>
    tester.state<HostState>(find.byType(Host));

Finder page(int number) => find.descendant(
  of: find.byType(NumberPaginator),
  matching: find.text('$number'),
);
