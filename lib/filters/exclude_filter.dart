import 'filter.dart';

/// Extracts and maintains an exclusion regular expression from search text.
///
/// Recognizes the `exclude:` search directive, whose argument can be either
/// a parenthesized regular expression or an unparenthesized term.
///
/// Invalid expressions are ignored, retaining the previously valid
/// expression until a valid replacement is provided.
class ExcludeFilter implements Filter {
  static final pattern = RegExp(r'\s*(?<exclude>exclude:(?<exclude_term>\(.*?\)|[^(\s]\S*))\s*', caseSensitive: false);

  /// The currently active exclusion expression.
  ///
  /// An empty expression means that no exclusion is active.
  var exclusionExpression = RegExp('', caseSensitive: false);

  /// Updates [exclusionExpression] using the supplied search [text].
  ///
  /// When multiple exclusion directives are present, the last matching
  /// directive is used. If no directive is present, the expression is
  /// reset to empty.
  ///
  /// An invalid expression does not replace the previous expression.
  @override
  void update(String text) {
    final match = pattern.allMatches(text).lastOrNull;
    if (match != null) {
      try {
        final excludeTerm = match.namedGroup('exclude_term')!;
        if (excludeTerm != exclusionExpression.pattern) {
          exclusionExpression = RegExp(excludeTerm, caseSensitive: false);
        }
      } on FormatException {
        // Capturing each keystroke of the search means an incomplete regex is possible. We make no updates.
      }
    } else {
      if (exclusionExpression.pattern.isNotEmpty) {
        exclusionExpression = RegExp('', caseSensitive: false);
      }
    }
  }
}