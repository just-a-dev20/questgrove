import 'days.dart';

/// Everything a user does is one immutable event. The game state is computed
/// from the set of events, so two devices merge by joining their sets.
class GroveEvent {
  const GroveEvent({
    required this.id,
    required this.type,
    required this.day,
    required this.ts,
    this.hour = 12,
    this.data = const {},
  });

  final String id;
  final String type;

  /// Local date of the user when it happened.
  final String day;

  /// Milliseconds since the epoch, for ordering within a day.
  final int ts;

  /// Local hour of the user, 0 to 23.
  final int hour;
  final Map<String, dynamic> data;

  static const areaAdd = 'area_add';
  static const areaRemove = 'area_remove';
  static const plan = 'plan';
  static const swap = 'swap';
  static const practice = 'practice';
  static const milestone = 'milestone';
  static const weekly = 'weekly';
  static const chest = 'chest';
  static const undo = 'undo';

  /// Written by the server only, when a league week closes.
  static const league = 'league';

  static const clientTypes = {
    areaAdd,
    areaRemove,
    plan,
    swap,
    practice,
    milestone,
    weekly,
    chest,
    undo,
  };

  static final _idPattern = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

  /// Throws [FormatException] when the shape is wrong.
  factory GroveEvent.fromJson(Map<String, dynamic> m) {
    final id = m['id'], type = m['type'], day = m['day'], ts = m['ts'];
    final hour = m['h'] ?? 12, data = m['data'] ?? const <String, dynamic>{};
    if (id is! String ||
        !_idPattern.hasMatch(id) ||
        type is! String ||
        !(clientTypes.contains(type) || type == league) ||
        day is! String ||
        !isValidDay(day) ||
        ts is! int ||
        ts < 0 ||
        hour is! int ||
        hour < 0 ||
        hour > 23 ||
        data is! Map<String, dynamic>) {
      throw const FormatException('event');
    }
    return GroveEvent(
      id: id,
      type: type,
      day: day,
      ts: ts,
      hour: hour,
      data: data,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'day': day,
    'ts': ts,
    'h': hour,
    if (data.isNotEmpty) 'data': data,
  };

  static int compare(GroveEvent a, GroveEvent b) {
    var c = a.day.compareTo(b.day);
    if (c == 0) c = a.ts.compareTo(b.ts);
    return c != 0 ? c : a.id.compareTo(b.id);
  }
}
