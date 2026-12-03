import 'dart:math';

import 'utils.dart';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provides globally accessible settings with persistent storage.
///
/// Call [init] before accessing any notifiers or invoking any setters.
class Settings {
  static const keyLogHeadLength = 'log_head_length';
  static const keyLogTailLength = 'log_tail_length';
  static const keyUseModManifest = 'use_mod_manifest';
  static const keyUseCutOffDate = 'use_cut_off_date';
  static const keyCutOffDate = 'cut_off_date';
  static const keyDeprecatedAndOldWhitelist = 'deprecated_and_old_whitelist';
  static const keyProblematicModlist = 'problematic_modlist';
  static const keyMentionAiMods = 'mention_ai_mods';
  static const keyConsoleEventMaxLines = 'console_event_max_lines';
  static const keyTextSizeCopyThreshold = 'text_size_copy_threshold';

  static late final SharedPreferencesWithCache _prefs;
  static late final ValueNotifier<int> logHeadLength;
  static late final ValueNotifier<int> logTailLength;
  static late final ValueNotifier<bool> useModManifest;
  static late final ValueNotifier<bool> useCutOffDate;
  static late final ValueNotifier<DateTime?> cutOffDate;
  static late final ValueNotifier<List<String>> deprecatedAndOldWhitelist;
  static late final ValueNotifier<List<String>> problematicModlist;
  static late final ValueNotifier<bool> mentionAiMods;
  static late final ValueNotifier<int> consoleEventMaxLines;
  static late final ValueNotifier<int> textSizeCopyThreshold;

  static DateTime? get cutOffDateEffective => useCutOffDate.value ? cutOffDate.value : null;

  /// [cutOffDate] formatted as `YYYY-MM-DD`, or `N/A` if unset.
  static String get cutOffDateString {
    if (cutOffDate.value != null) {
      final d = cutOffDate.value!;
      return '${d.year.toString()}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
    }
    return 'N/A';
  }

  /// Initializes settings from persistent storage.
  ///
  /// Missing or invalid stored values fall back to their defaults.
  static Future<void> init() async {
    _prefs = await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions());
    // Sanitize all values because persistent storage cannot be assumed to contain valid data.
    logHeadLength = ValueNotifier(max(0, _initValue(keyLogHeadLength, _prefs.getInt, 25)));
    logTailLength = ValueNotifier(max(0, _initValue(keyLogTailLength, _prefs.getInt, 5)));
    useModManifest = ValueNotifier(_initValue(keyUseModManifest, _prefs.getBool, true));
    useCutOffDate = ValueNotifier(_initValue(keyUseCutOffDate, _prefs.getBool, false));
    cutOffDate = ValueNotifier(DateTime.tryParse(_initValue(keyCutOffDate, _prefs.getString, '')));
    deprecatedAndOldWhitelist = ValueNotifier(normalizeItems(_initValue(keyDeprecatedAndOldWhitelist, _prefs.getStringList, [])));
    problematicModlist = ValueNotifier(normalizeItems(_initValue(keyProblematicModlist, _prefs.getStringList, [])));
    mentionAiMods = ValueNotifier(_initValue(keyMentionAiMods, _prefs.getBool, true));
    consoleEventMaxLines = ValueNotifier(max(0, _initValue(keyConsoleEventMaxLines, _prefs.getInt, 7)));
    textSizeCopyThreshold = ValueNotifier(max(0, _initValue(keyTextSizeCopyThreshold, _prefs.getInt, 2000)));
  }

  static T _initValue<T>(String key, T? Function(String) func, T fallback) {
    try {
      return func(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> setLogHeadLength(int value) async {
    if (value < 0) {
      value = 0;
    }
    if (logHeadLength.value != value) {
      logHeadLength.value = value;
      await _prefs.setInt(keyLogHeadLength, value);
    }
  }

  static Future<void> setLogTailLength(int value) async {
    if (value < 0) {
      value = 0;
    }
    if (logTailLength.value != value) {
      logTailLength.value = value;
      await _prefs.setInt(keyLogTailLength, value);
    }
  }

  static Future<void> setUseModManifest(bool value) async {
    if (useModManifest.value != value) {
      useModManifest.value = value;
      await _prefs.setBool(keyUseModManifest, value);
    }
  }

  static Future<void> setUseCutOffDate(bool value) async {
    if (useCutOffDate.value != value) {
      useCutOffDate.value = value;
      await _prefs.setBool(keyUseCutOffDate, value);
    }
  }

  static Future<void> setCutOffDate(DateTime? date) async {
    if (date != null) {
      cutOffDate.value = date;
      await _prefs.setString(keyCutOffDate, date.toIso8601String());
    }
  }

  static Future<void> setDeprecatedAndOldWhitelist(List<String> items) async {
    if (!listEquals(deprecatedAndOldWhitelist.value, items)) {
      deprecatedAndOldWhitelist.value = items;
      await _prefs.setStringList(keyDeprecatedAndOldWhitelist, items);
    }
  }

  static Future<void> setProblematicModlist(List<String> items) async {
    if (!listEquals(problematicModlist.value, items)) {
      problematicModlist.value = items;
      await _prefs.setStringList(keyProblematicModlist, items);
    }
  }

  static Future<void> setMentionAiMods(bool value) async {
    if (mentionAiMods.value != value) {
      mentionAiMods.value = value;
      await _prefs.setBool(keyMentionAiMods, value);
    }
  }

  static Future<void> setConsoleEventMaxLines(int value) async {
    if (value < 0) {
      value = 0;
    }
    if (consoleEventMaxLines.value != value) {
      consoleEventMaxLines.value = value;
      await _prefs.setInt(keyConsoleEventMaxLines, value);
    }
  }

  static Future<void> setTextSizeCopyThreshold(int value) async {
    if (value < 0) {
      value = 0;
    }
    if (textSizeCopyThreshold.value != value) {
      textSizeCopyThreshold.value = value;
      await _prefs.setInt(keyTextSizeCopyThreshold, value);
    }
  }
}