import 'package:log_viewer/constants.dart';
import 'package:log_viewer/settings.dart';

/// Represents a BepInEx plugin.
///
/// A mod technically represents an entry in a mod store, such as Thunderstore.
/// While most mods contain exactly one BepInEx plugin, it is also possible to
/// contain multiple.
///
/// In the general case, a plugin is identified by the log line:
/// ```
/// [Info : BepInEx] Loading [<plugin name>]
/// ```
/// The BepInEx variant used by RoR2 also logs:
/// ```
/// [Info : BepInEx] TS Manifest: <manifest name>
/// ```
///
/// A [Mod] instance holds both plugin-level data, such as its BepInEx name,
/// and data relating to the mod containing it, such as its deprecation
/// status. Since the manifest is shared by all plugins belonging to a mod,
/// some information may be duplicated across instances.
///
/// Mod-related data is managed by [ModManager] and cannot be populated from
/// the mod store unless a valid manifest is identified.
class Mod {
  static final _versionPattern = RegExp(r'^(.*)-(\d+).(\d+).(\d+)');

  /// The full Thunderstore manifest name, in `Author-Mod-Version` format.
  ///
  /// [Constants.noManifestModName] is used if no manifest is associated with
  /// this plugin.
  ///
  /// This is unrelated to the BepInPlugin GUID stored in [bepInName] and
  /// bears the same name as the data fetched from the Thunderstore API.
  late final String guid;

  /// The name a BepInPlugin attribute logs during loading.
  late final String bepInName;

  /// The [guid] name without the version component.
  ///
  /// Even though this implies the most complete name, it simply bears the
  /// same name as the data fetched from the Thunderstore API.
  late final String fullName;

  /// This mod's [Version].
  ///
  /// This is parsed from the version contained in [guid].
  late final Version version;

  /// This mod's index in the mod list.
  late final int index;

  /// A bitmask of [ModLabel]s associated with this mod.
  int labels = ModLabel.none;

  /// The URL of the associated mod store entry.
  String url = 'Not set';

  /// The Thunderstore categories associated with this mod.
  ///
  /// Updating the categories also updates [isAi].
  List<String> get categories => _categories;
  set categories(List<String> value) {
    _categories = value;
    isAi = value.contains('AI Generated');
  }
  List<String> _categories = [];

  /// Whether this mod is marked as deprecated.
  bool get isDeprecated => labels & ModLabel.deprecated > 0;
  set isDeprecated(bool value) {
    if (value) {
      labels |= ModLabel.deprecated;
    } else {
      labels &= ~ModLabel.deprecated;
    }
  }

  /// Whether this mod was last updated before the user-defined date.
  bool get isOld => labels & ModLabel.old > 0;
  set isOld(bool value) {
    if (value) {
      labels |= ModLabel.old;
    } else {
      labels &= ~ModLabel.old;
    }
  }

  /// Whether this mod is considered problematic by the user.
  bool get isProblematic => labels & ModLabel.problematic > 0;
  set isProblematic(bool value) {
    if (value) {
      labels |= ModLabel.problematic;
    } else {
      labels &= ~ModLabel.problematic;
    }
  }

  /// Whether this mod is marked as AI-generated.
  ///
  /// This is always false if AI mod mentions are disabled in [Settings].
  bool get isAi => labels & ModLabel.ai > 0;
  set isAi(bool value) {
    if (Settings.mentionAiMods.value && value) {
      labels |= ModLabel.ai;
    } else {
      labels &= ~ModLabel.ai;
    }
  }

  /// Whether this plugin entry is selected in the UI.
  bool isSelected = false;

  /// Whether this mod's version is the latest available on Thunderstore.
  bool isLatestVersion = true;

  /// Whether this is the only plugin with this [guid].
  bool isUnique = true;

  /// Creates a mod from its manifest name and BepInEx plugin name.
  ///
  /// Attempts to extract [fullName] and [version] from [guid]. If this fails,
  /// as a fallback [fullName] is set to [guid] and [version] to `1.0.0`.
  Mod(this.guid, this.bepInName) {
    final name = _versionPattern.firstMatch(guid);
    if (name != null) {
      fullName = name.group(1)!;
      version = Version(name.group(2)!, name.group(3)!, name.group(4)!);
    } else {
      fullName = guid;
      version = Version('1', '0', '0');
    }
  }

  /// This plugin's unique name.
  ///
  /// When manifest information is disabled in [Settings], uses [bepInName],
  /// which is unique by definition. Otherwise, uses [guid] if [isUnique] is
  /// true, or combines [guid] and [bepInName] if it is false.
  String get name {
    if (Settings.useModManifest.value) {
      return isUnique ? guid : '$guid [$bepInName]';
    }
    return bepInName;
  }

  /// Whether a valid manifest is related to this mod.
  bool get hasManifest => guid != Constants.noManifestModName;

  /// Whether this mod is considered to have a valid manifest.
  ///
  /// Always true when manifest information is disabled in [Settings].
  ///
  /// Mods with a missing manifest are automatically flagged as problematic,
  /// as this may indicate a corrupt or manual installation. However, some
  /// games do not naturally log manifest information, which would otherwise
  /// cause every mod to be flagged. This property accounts for that.
  bool get hasManifestEffective => !Settings.useModManifest.value || hasManifest;
}

/// Represents a semantic version consisting of major, minor, and patch
/// components.
class Version {
  final String major;
  final String minor;
  final String patch;

  Version(this.major, this.minor, this.patch);

  @override
  String toString() {
    return '$major.$minor.$patch';
  }
}

/// Defines bit flags representing labels that can be associated with a mod.
class ModLabel {
  static const none = 0;
  static const deprecated = 1 << 0;
  static const old = 1 << 1;
  static const problematic = 1 << 2;
  static const ai = 1 << 3;
}