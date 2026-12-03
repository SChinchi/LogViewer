import 'dart:math';

import 'filter.dart';

/// Extracts and maintains a list index range from search text.
///
/// Recognizes the `range:start..end` directive. Negative indices are
/// interpreted relative to the end of the list, while omitted or invalid
/// boundaries default to the beginning or end of the list, respectively.
///
/// The calculated boundaries are exposed through [eventStart] and [eventEnd].
class RangeFilter implements Filter {
  /// Creates a range filter with default boundaries.
  ///
  /// [length] must be initialized before calling [update].
  RangeFilter(this.startIndex, this.endIndex) {
    eventStart = startIndex;
    eventEnd = endIndex;
  }

  static final pattern = RegExp(r'\s*(?<range>range:(?<r0>-?\d*)\.\.(?<r1>-?\d*))\s*', caseSensitive: false);
  static const intMin = ~(-1 >>> 1);

  /// Default start boundary.
  final int startIndex;

  /// Default end boundary.
  final int endIndex;

  /// The length of the list used for the boundaries.
  ///
  /// Must be initialized before calling [update].
  ///
  /// Negative indices calculate the boundary relative to this length.
  late int length;

  /// Calculated start boundary.
  var eventStart = 0;

  /// Calculated end boundary.
  ///
  /// This is always zero or negative so it can be used like:
  ///
  /// ```dart
  /// someList.sublist(eventStart, someList.length + eventEnd)
  /// ```
  var eventEnd = 0;

  /// Updates [eventStart] and [eventEnd] from the supplied search [text].
  ///
  /// Positive indices are interpreted from the beginning of the list, while
  /// negative indices are interpreted relative to its [length].
  ///
  /// Missing or invalid boundaries default to their respective values of
  /// [startIndex] and [endIndex]. If no directive is present, both boundaries
  /// are reset to their defaults.
  ///
  /// If multiple directives are present, only the last one takes effect.
  @override
  void update(String text) {
    final match = pattern.allMatches(text).lastOrNull;
    if (match != null) {
      final r0 = match.namedGroup('r0');
      final r1 = match.namedGroup('r1');
      final start = r0 != null ? int.tryParse(r0) ?? startIndex : startIndex;
      eventStart = start >= 0 ? min(start, length) : max(startIndex, length+start);
      final end = r1 != null ? int.tryParse(r1) ?? intMin : intMin;
      eventEnd = end > 0 ? max(end-length, -length) : end == intMin ? startIndex : max(-length, end);
    } else {
      eventStart = startIndex;
      eventEnd = endIndex;
    }
  }
}