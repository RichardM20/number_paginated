/// The position of the items on screen among all the items, counting from one.
///
/// In "21 to 40 of 340", [first] is 21, [last] is 40 and [total] is 340.
class PageRange {
  /// Creates a range.
  const PageRange({required this.first, required this.last, this.total});

  /// Position of the first item on screen, or zero if there are none.
  final int first;

  /// Position of the last item on screen, or zero if there are none.
  final int last;

  /// How many items exist across all pages, or null if it is unknown.
  final int? total;
}
