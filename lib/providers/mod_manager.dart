import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:log_viewer/database.dart';
import 'package:log_viewer/models/mod.dart';
import 'package:log_viewer/settings.dart';

/// Categories available when filtering the mod list.
enum ModFilter {
  // ignore: constant_identifier_names
  All,
  // ignore: constant_identifier_names
  Deprecated,
  // ignore: constant_identifier_names
  Old,
  // ignore: constant_identifier_names
  Problematic,
  // ignore: constant_identifier_names
  AI,
}

/// Number of mods in each issue category.
///
/// A single mod can count towards more than one category.
typedef ModIssueCounts = ({int deprecated, int old, int problematic, int ai});

/// Maintains the collection of mods identified in the loaded log.
///
/// Handles mod classification, filtering, selection, and metadata management.
/// Synchronizes locally stored metadata with information from Thunderstore.
class ModManager extends ChangeNotifier {
  /// Creates a manager from the mod data returned by [parser].
  ///
  /// Triggers an initial asynchronous metadata update, fetching missing or
  /// outdated information from the Thunderstore API.
  ModManager(Map<String, dynamic> data) {
    for (final modData in data['mods']) {
      final mod = List<String>.from(modData);
      _add(Mod(mod[0], mod[1]));
    }
    updateModData();

    Settings.useModManifest.addListener(updateModData);
    Settings.useCutOffDate.addListener(updateModData);
    Settings.cutOffDate.addListener(updateModData);
    Settings.deprecatedAndOldWhitelist.addListener(updateModData);
    Settings.problematicModlist.addListener(updateModData);
    Settings.mentionAiMods.addListener(updateModData);
  }

  @override
  void dispose() {
    Settings.useModManifest.removeListener(updateModData);
    Settings.useCutOffDate.removeListener(updateModData);
    Settings.cutOffDate.removeListener(updateModData);
    Settings.deprecatedAndOldWhitelist.removeListener(updateModData);
    Settings.problematicModlist.removeListener(updateModData);
    Settings.mentionAiMods.removeListener(updateModData);
    mods.clear();
    filteredMods.clear();
    super.dispose();
  }

  /// All mods. Should not be modified.
  ///
  /// This collection is retained when filters are applied.
  final mods = <Mod>[];

  /// Mods that satisfy the currently active filters.
  ///
  /// Contains references to mods in [mods], rather than independent
  /// copies of those mods.
  final filteredMods = <Mod>[];

  /// Whether at least one mod is currently selected in the UI.
  var isInSelectionMode = false;

  /// The only selected mod, or null if none or multiple are selected.
  Mod? singleSelection;

  // Some mods contain multiple plugins, which are loaded individually
  // but refer to the same manifest name.
  final _nameToMod = <String, List<Mod>>{};

  /// The cached [ModIssueCounts] for the current mod list.
  ModIssueCounts get issueCounts => _issueCounts;
  ModIssueCounts _issueCounts = (deprecated: 0, old: 0, problematic: 0, ai: 0);

  /// The filter applied to [mods] when calculating [filteredMods].
  ModFilter get filter => _filter;
  set filter(ModFilter value)
  {
    if (_filter == value) {
      return;
    }
    _filter = value;
    _recalculateFilteredMods();
  }
  var _filter = ModFilter.All;

  /// The regular expression used to filter [mods] by name.
  ///
  /// When updated to a different value [filteredMods] is recalculated.
  ///
  /// If the expression is invalid when setting it, the previous value remains
  /// active.
  String get searchString => _searchString.pattern;
  set searchString(String value) {
    if (value != _searchString.pattern) {
      try {
        _searchString = RegExp(value, caseSensitive: false);
        _recalculateFilteredMods();
      } on FormatException catch (_) {
        // Capturing each keystroke of the search means an invalid regex is possible.
      }
    }
  }
  var _searchString = RegExp('', caseSensitive: false);

  bool _passesFilter(Mod mod) {
    if (_filter == ModFilter.All
        || (_filter == ModFilter.Deprecated && mod.isDeprecated)
        || (_filter == ModFilter.Old && mod.isOld && !mod.isDeprecated)
        || (_filter == ModFilter.Problematic && mod.isProblematic)
        || (_filter == ModFilter.AI && mod.isAi)) {
      return _searchString.pattern.isEmpty || mod.name.contains(_searchString);
    }
    return false;
  }

  void _recalculateFilteredMods() {
    filteredMods.clear();
    for (final mod in mods) {
      if (_passesFilter(mod)) {
        filteredMods.add(mod);
      }
    }
    notifyListeners();
  }

  void _updateAmbiguousMods() {
    final problematicModlist = Settings.problematicModlist.value;
    for (final mod in mods) {
      if (!mod.hasManifest || _nameToMod[mod.fullName]!.length > 1) {
        // Manual mods are not updated when we fetch Thunderstore data, so we do it... manually.
        mod.isProblematic = problematicModlist.contains(mod.guid) || !mod.hasManifestEffective;
        mod.isUnique = false;
      }
    }
  }

  void _recalculateModIssues() {
    var deprecated = 0,
        old = 0,
        problematic = 0,
        ai = 0;
    for (final mod in mods) {
      if (mod.isDeprecated) deprecated++;
      if (mod.isOld) old++;
      if (mod.isProblematic) problematic++;
      if (mod.isAi) ai++;
    }
    _issueCounts = (deprecated: deprecated, old: old, problematic: problematic, ai: ai);
  }

  void _refreshDerivedState() {
    _updateAmbiguousMods();
    _recalculateModIssues();
    _recalculateFilteredMods();
  }

  void _add(Mod mod) {
    mod.index = mods.length;
    mods.add(mod);
    if (_passesFilter(mod)) {
      filteredMods.add(mod);
    }
    if (!_nameToMod.containsKey(mod.fullName)) {
      _nameToMod[mod.fullName] = [];
    }
    _nameToMod[mod.fullName]!.add(mod);
  }

  /// Returns all plugins associated with the given mod [fullName], if any.
  List<Mod>? getModPlugins(String fullName) {
    return _nameToMod[fullName];
  }

  /// Toggles the selection state of [mod] and updates the selection properties.
  void toggleSelected(Mod mod) {
    mod.isSelected = !mod.isSelected;
    final selectedMods = mods.where((m) => m.isSelected).toList();
    isInSelectionMode = selectedMods.isNotEmpty;
    singleSelection = selectedMods.length == 1 ? selectedMods.first : null;
    notifyListeners();
  }

  /// Clears all mod selections and exits selection mode.
  void clearSelections() {
    if (isInSelectionMode) {
      for (final mod in mods) {
        mod.isSelected = false;
      }
      isInSelectionMode = false;
      singleSelection = null;
      notifyListeners();
    }
  }

  /// Updates mod metadata using locally cached and Thunderstore data.
  ///
  /// Applies available metadata from the local SQLite database first,
  /// then fetches missing or outdated entries from Thunderstore if needed.
  /// Notifies listeners after applying cached data and, when a remote
  /// update is required, again after the request completes.
  Future<void> updateModData() async {
    await DB.init();
    final query = await DB.allMods();
    final toUpdate = <String>{};
    final now = DateTime.now();
    final cutOffDate = Settings.cutOffDateEffective;
    final deprecatedAndOldWhitelist = Settings.deprecatedAndOldWhitelist.value;
    final problematicModlist = Settings.problematicModlist.value;
    for (final mod in mods) {
      final entry = query[mod.fullName];
      if (entry != null) {
        final whitelisted = deprecatedAndOldWhitelist.contains(mod.fullName);
        final categories = entry.categories;
        final url = entry.url;
        mod.isDeprecated = !whitelisted && entry.isDeprecated == 1;
        mod.isOld = !whitelisted
            && cutOffDate != null
            && DateTime
                .parse(entry.dateTs)
                .difference(cutOffDate)
                .isNegative
            && !mod.isDeprecated;
        if (now
            .difference(DateTime.parse(entry.dateDb))
            .inHours > 1 || entry.latestVersion == null) {
          toUpdate.add(mod.fullName);
        } else {
          mod.isLatestVersion = mod.version.toString() == entry.latestVersion;
        }
        mod.isProblematic = problematicModlist.contains(mod.guid) || !mod.hasManifestEffective;
        if (categories == null) {
          toUpdate.add(mod.fullName);
        } else {
          mod.categories = categories.split(';');
        }
        if (url == null) {
          toUpdate.add(mod.fullName);
        } else {
          mod.url = url;
        }
      } else {
        toUpdate.add(mod.fullName);
      }
    }

    // Update the UI now for any mods where the database suffices.
    // And if we make an http request, we will have another update later.
    _refreshDerivedState();

    if (toUpdate.isNotEmpty) {
      try {
        final response = await http.get(Uri.parse('https://thunderstore.io/api/v1/package/'));
        if (response.statusCode == 200) {
          final body = jsonDecode(response.body) as List;
          for (final tsMod in body) {
            final fullName = tsMod['full_name'];
            if (toUpdate.contains(fullName)) {
              final modPlugins = getModPlugins(fullName);
              if (modPlugins != null) {
                final latestVersion = tsMod['versions'].first['version_number'];
                final categories = (tsMod['categories'] as List).cast<String>();
                final url = tsMod['package_url'];
                for (final mod in modPlugins) {
                  final whitelisted = deprecatedAndOldWhitelist.contains(mod.fullName);
                  mod.isDeprecated = !whitelisted && tsMod['is_deprecated'];
                  mod.isOld = !whitelisted
                      && cutOffDate != null
                      && DateTime
                          .parse(tsMod['date_updated'])
                          .difference(cutOffDate)
                          .isNegative
                      && !mod.isDeprecated;
                  mod.isProblematic = problematicModlist.contains(mod.guid) || !mod.hasManifestEffective;
                  mod.isLatestVersion = mod.version.toString() == latestVersion;
                  mod.categories = categories;
                  mod.url = url;
                }
                final entry = Entry(
                  fullName: fullName,
                  dateTs: tsMod['date_updated'],
                  dateDb: now.toIso8601String(),
                  isDeprecated: tsMod['is_deprecated'] ? 1 : 0,
                  latestVersion: latestVersion,
                  categories: categories.join(';'),
                  url: url,
                );
                DB.insertMod(entry);
                toUpdate.remove(fullName);
                if (toUpdate.isEmpty) {
                  break;
                }
              }
            }
          }
        }
      } on Exception catch (_) {
        // Fallback to assigning any old values we still have in the database.
        for (final fullName in toUpdate) {
          final entry = query[fullName];
          if (entry != null) {
            final modPlugins = getModPlugins(fullName);
            if (modPlugins != null) {
              final categories = entry.categories?.split(';') ?? [];
              for (final mod in modPlugins) {
                final whitelisted = deprecatedAndOldWhitelist.contains(mod.fullName);
                mod.isDeprecated = !whitelisted && entry.isDeprecated == 1;
                mod.isOld = !whitelisted
                    && cutOffDate != null
                    && DateTime
                        .parse(entry.dateTs)
                        .difference(cutOffDate)
                        .isNegative
                    && !mod.isDeprecated;
                mod.isProblematic = problematicModlist.contains(mod.guid) || !mod.hasManifestEffective;
                mod.isLatestVersion = mod.version.toString() == entry.latestVersion;
                mod.categories = categories;
                mod.url = entry.url ?? 'Missing';
              }
            }
          }
        }
      } finally {
        _refreshDerivedState();
      }
    }
  }
}