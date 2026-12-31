// See page_content.dart for why this library is still used.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:number_paginated_list/src/models/page_range.dart';
import 'package:number_paginated_list/src/models/paginator_options.dart';

/// Shows the page numbers, the range of items and the page size selector.
class PaginatorBar extends StatelessWidget {
  /// Creates the bar around [paginator].
  const PaginatorBar({
    super.key,
    required this.paginator,
    required this.options,
    required this.range,
    required this.limit,
    required this.onLimitChanged,
  });

  /// The page numbers.
  final Widget paginator;

  /// What else to show.
  final PaginatorOptions options;

  /// The items on screen.
  final PageRange range;

  /// Number of items per page.
  final int limit;

  /// Called when the user chooses another page size.
  final void Function(int limit) onLimitChanged;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (options.rangeBuilder case final builder?)
        builder(context, range)
      else if (options.showRange && range.first > 0)
        _RangeText(range),
      if (options.pageSizeBuilder case final builder?)
        builder(context, limit, onLimitChanged)
      else if (options.pageSizes.isNotEmpty)
        _PageSizeSelector(
          limit: limit,
          sizes: options.pageSizes,
          onChanged: onLimitChanged,
        ),
    ];
    if (details.isEmpty) return _limitWidth(paginator);

    return _limitWidth(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [paginator, _DetailsRow(details)],
      ),
    );
  }

  Widget _limitWidth(Widget child) => switch (options.maxWidth) {
    null => child,
    final maxWidth => Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  };
}

/// Places the texts and controls under the page numbers.
class _DetailsRow extends StatelessWidget {
  const _DetailsRow(this.children);

  final List<Widget> children;

  /// Below this height, such as on a phone in landscape, a second line would
  /// leave the items without space.
  static const _shortWindow = 500;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 8);
    if (MediaQuery.sizeOf(context).height < _shortWindow) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(spacing: 24, children: children),
      );
    }
    return Padding(
      padding: padding,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 24,
        children: children,
      ),
    );
  }
}

/// The texts come from Flutter, which already has them in many languages.
MaterialLocalizations _textsOf(BuildContext context) =>
    Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) ??
    const DefaultMaterialLocalizations();

class _RangeText extends StatelessWidget {
  const _RangeText(this.range);

  final PageRange range;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(switch (range.total) {
      final total? => _textsOf(
        context,
      ).pageRowsInfoTitle(range.first, range.last, total, false),
      null => '${range.first}–${range.last}',
    }),
  );
}

class _PageSizeSelector extends StatelessWidget {
  const _PageSizeSelector({
    required this.limit,
    required this.sizes,
    required this.onChanged,
  });

  final int limit;
  final List<int> sizes;
  final void Function(int limit) onChanged;

  @override
  Widget build(BuildContext context) {
    // The current size can be one that the user cannot choose.
    final choices = {...sizes, limit}.toList()..sort();
    final label = _textsOf(context).rowsPerPageTitle;
    // Counted in letters, so that it also depends on the size of the text.
    final width =
        MediaQuery.sizeOf(context).width /
        MediaQuery.textScalerOf(context).scale(14);
    final hasRoomForLabel = width > 22;
    return Material(
      type: MaterialType.transparency,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasRoomForLabel) ...[Text(label), const SizedBox(width: 8)],
          DropdownButton<int>(
            value: limit,
            // Null lets the menu grow with the size of the text.
            itemHeight: null,
            underline: const SizedBox.shrink(),
            items: [
              for (final size in choices)
                DropdownMenuItem(value: size, child: Text('$size')),
            ],
            onChanged: (size) {
              if (size != null && size != limit) onChanged(size);
            },
          ),
        ],
      ),
    );
  }
}
