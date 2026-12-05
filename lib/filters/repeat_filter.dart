import 'filter.dart';

/// Extracts and maintains a repeat [threshold] from search text.
///
/// Recognizes the `repeat:number` directive. A missing or invalid directive
/// resets the threshold to zero. If multiple directives are present, only
/// the last one takes effect.
class RepeatFilter implements Filter {
  static final pattern = RegExp(r'\s*(?<repeat>repeat:(?<repeat_num>\d+))\s*', caseSensitive: false);

  /// Current repeat threshold, or zero when the filter is inactive.
  var threshold = 0;

  /// Updates [threshold] from the supplied search [text].
  ///
  /// If the directive is not found, it resets to 0.
  @override
  void update(String text) {
    final match = pattern.allMatches(text).lastOrNull;
    threshold = match != null ? int.tryParse(match.namedGroup('repeat_num')!) ?? 0 : 0;
  }
}