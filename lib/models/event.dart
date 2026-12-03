import 'dart:ui';

import 'package:expandable/expandable.dart';
import 'package:log_viewer/parser.dart' as parser;
import 'package:log_viewer/themes/themes.dart';

/// Represents an individual log event parsed from a BepInEx log file.
///
/// The general format is:
/// ```
/// prefix[severity:source] message
/// ```
/// where the prefix is optional. For example, it may contain a timestamp
/// added by AsyncLoggers.
///
/// Also maintains presentation-related state, such as the event's display
/// color and expandable state.
class Event {
  /// The severity index corresponding to [Constants.logSeverity].
  late int severity;

  /// The logger source, e.g. `Unity Log` or a mod's name.
  late String source;

  /// The main event text, excluding any header information.
  late String message;

  /// The complete event text, including any header information.
  late String fullString;

  /// The complete event text, excluding the header prefix.
  ///
  /// Used primarily for string equality comparisons when the prefix contains
  /// variable information, such as a timestamp.
  late String fullStringNoPrefix;

  /// The display color associated with this event's [severity].
  ///
  /// Red for errors and higher, yellow for warnings, and white otherwise.
  late Color color;

  /// This event's index in the event list, also used as its unique identifier.
  late int index;

  /// The number of times this event is repeated consecutively in the log file.
  ///
  /// For example, three consecutive identical events are represented by one
  /// event with a repeat count of 2.
  int repeat = 0;

  /// The index of the related [Mod], if this event is associated with one.
  int? modIndex;

  /// Controls this event's expandable state in the UI.
  final controller = ExpandableController();

  /// Creates an event from the supplied log components.
  Event(String prefix, String logLevel, source, String message, String fullString) {
    final data = parser.Event(prefix, logLevel, source, message, fullString);
    severity = data.severity;
    this.source = data.source;
    this.message = data.message;
    this.fullString = data.fullString;
    fullStringNoPrefix = data.fullStringNoPrefix;
    color = (data.color == null) ? AppTheme.primaryColor : Color(data.color!);
    index = data.index;
    repeat = data.repeat;
    modIndex = data.modIndex;
  }

  /// Creates a copy of [event].
  ///
  /// Copies the event data but creates a new, independent expandable
  /// [controller].
  Event.clone(Event event) {
    severity = event.severity;
    source = event.source;
    message = event.message;
    fullString = event.fullString;
    fullStringNoPrefix = event.fullStringNoPrefix;
    color = event.color;
    index = event.index;
    repeat = event.repeat;
    modIndex = event.modIndex;
  }

  /// Creates an event from its serialized representation.
  Event.fromJson(Map<String, dynamic> data) {
    severity = data['severity'] as int;
    source = data['source'];
    message = data['message'];
    fullString = data['fullString'];
    fullStringNoPrefix = data['fullStringNoPrefix'];
    final colorValue = data['color'] as int?;
    color = (colorValue == null) ? AppTheme.primaryColor : Color(colorValue);
    index = data['index'] as int;
    repeat = data['repeat'] as int;
    modIndex = data['modIndex'] as int?;
  }

  void dispose() {
    controller.dispose();
  }
}