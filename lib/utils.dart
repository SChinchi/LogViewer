import 'dart:io';

import 'package:flutter/foundation.dart';

/// Provides information about the current platform.
class Environment {
  static bool get isWeb => kIsWeb;
  static bool get isWindows => !kIsWeb && Platform.isWindows;
  static bool get isMacOS => !kIsWeb && Platform.isMacOS;
  static bool get isLinux => !kIsWeb && Platform.isLinux;
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static bool get isIOS => !kIsWeb && Platform.isIOS;
  static bool get isMobile => Environment.isAndroid || Environment.isIOS;
}

/// Converts a string list of [items] to an invariant form.
///
/// Trims whitespace, removes empty and duplicate items, and sorts them
/// alphabetically.
List<String> normalizeItems(List<String> items) {
  return items
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toSet()
      .toList()
    ..sort();
}