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
  /// Creates a range filter for a collection of [length].
  ///
  /// Throws an [ArgumentError] if [length] is negative.
  RangeFilter(this.length) {
    if (length < 0) {
      throw ArgumentError.value(length, 'length', 'must be zero or positive');
    }
  }

  static final pattern = RegExp(r'\s*(?<range>range:(?<r0>-?\d*)\.\.(?<r1>-?\d*))\s*', caseSensitive: false);

  /// The length of the list used for the boundaries.
  ///
  /// Negative indices calculate the boundary relative to this length.
  final int length;

  /// Calculated start boundary.
  var start = 0;

  /// Calculated end boundary.
  var end = 0;

  /// Updates [start] and [end] based on the supplied search [text].
  ///
  /// Positive indices are interpreted relative to the beginning of the list,
  /// while negative indices are interpreted relative to its [length].
  /// [start] is clamped to the range 0..[length], and [end] to the range
  /// [start]..[length].
  ///
  /// Missing or invalid boundaries default to 0 for [start] and [length] for
  /// [end]. If no range directive is present, both boundaries are reset to
  /// these defaults.
  ///
  /// If multiple range directives are present, only the last one takes effect.
  ///
  /// Examples assuming a list of length 5:
  /// - `range:..`    -> 0, 5
  /// - `range:2..`   -> 2, 5
  /// - `range:..-1`  -> 0, 4
  /// - `range:-2..`  -> 3, 5
  /// - `range:1..-8` -> 1, 1 (the end cannot be lower than the start)
  @override
  void update(String text) {
    final match = pattern.allMatches(text).lastOrNull;
    if (match != null) {
      final r0 = match.namedGroup('r0');
      final r1 = match.namedGroup('r1');
      final startIndex = r0 != null ? int.tryParse(r0) ?? 0 : 0;
      start = startIndex >= 0 ? min(startIndex, length) : max(0, length + startIndex);
      final endIndex = r1 != null ? int.tryParse(r1) ?? length : length;
      end = endIndex >= 0 ? max(start, min(endIndex, length)) : max(start, length + endIndex);
    } else {
      start = 0;
      end = length;
    }
  }
}