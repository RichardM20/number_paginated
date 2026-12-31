import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:number_paginator/number_paginator.dart';

/// The default [NumberPaginator], adapted to large texts.
///
/// Its buttons have a fixed size, so large texts would be cut: page 1235 would
/// read as page 12. Here the buttons grow with the text, up to a limit, and
/// from there on the text stops growing.
class PageNumbers extends StatelessWidget {
  /// Creates the page numbers.
  const PageNumbers({
    super.key,
    required this.controller,
    required this.totalPages,
    required this.initialPage,
  });

  /// Tells which page is selected.
  final NumberPaginatorController controller;

  /// How many pages there are.
  final int totalPages;

  /// The page selected at first.
  final int initialPage;

  static const _height = 48.0;
  static const _buttonPadding = 8.0;
  static const _maxGrowth = 1.5;

  /// A little more than the width of a digit in the default text style.
  static const _digitWidth = 8.5;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder:
        (context, constraints) => _buildPaginator(
          context,
          // Square buttons as wide as this leave room for the current page
          // between the first one, the last one and both ellipses.
          widthPerButton: constraints.maxWidth / 5,
        ),
  );

  Widget _buildPaginator(
    BuildContext context, {
    required double widthPerButton,
  }) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final height = max(
      _height,
      min(_height * min(textScale, _maxGrowth), widthPerButton),
    );
    final widest = '$totalPages'.length * _digitWidth;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: max(1, (height - _buttonPadding) / widest),
      child: NumberPaginator(
        key: ObjectKey(controller),
        controller: controller,
        numberPages: totalPages,
        initialPage: initialPage,
        child: SizedBox(height: height, child: const NumberContent()),
      ),
    );
  }
}
