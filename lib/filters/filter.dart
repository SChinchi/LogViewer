/// Common interface for filters that extract their value from a search string.
abstract class Filter {
  /// Updates the filter's state using the supplied search [text].
  void update(String text);
}