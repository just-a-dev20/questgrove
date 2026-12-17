import 'catalog.dart';
import 'days.dart';
import 'engine.dart';
import 'rules.dart';

enum Pace { gentle, steady, bold }

const _paceEfforts = {
  Pace.gentle: [Effort.easy, Effort.easy, Effort.medium],
  Pace.steady: [Effort.easy, Effort.medium, Effort.medium],
  Pace.bold: [Effort.medium, Effort.medium, Effort.hard],
};

/// Picks the quests for [day]. Areas that were not practised for the longest
/// time come first; the rest is a stable shuffle per user and day.
List<PracticeRef> planQuests(GameState s, String day, Pace pace) {
  final areas = s.activeAreas.toList()
    ..sort((a, b) {
      final la = s.progress[a.id]!.lastDay ?? '';
      final lb = s.progress[b.id]!.lastDay ?? '';
      final c = la.compareTo(lb);
      return c != 0
          ? c
          : stableHash(
              '${s.seed}|$day|${a.id}',
            ).compareTo(stableHash('${s.seed}|$day|${b.id}'));
    });
  final out = <PracticeRef>[];
  if (areas.isEmpty) return out;
  for (var i = 0; i < Rules.questsPerDay; i++) {
    final area = areas[i % areas.length];
    final p = _pick(s, day, area, _paceEfforts[pace]![i], out);
    if (p != null) out.add((area: area.id, practice: p));
  }
  return out;
}

/// Another quest for the place of [old], or null when there is none left.
PracticeRef? swapQuest(
  GameState s,
  String day,
  List<PracticeRef> quests,
  PracticeRef old,
) {
  final effort = s.areas[old.area]!.practices[old.practice].effort;
  final areas = s.activeAreas.toList()
    ..sort((a, b) {
      int used(Area x) => quests.where((q) => q.area == x.id).length;
      final c = used(a).compareTo(used(b));
      return c != 0
          ? c
          : stableHash(
              '${s.seed}|swap|$day|${a.id}',
            ).compareTo(stableHash('${s.seed}|swap|$day|${b.id}'));
    });
  for (final area in areas) {
    final p = _pick(s, day, area, effort, quests);
    if (p != null) return (area: area.id, practice: p);
  }
  return null;
}

int? _pick(
  GameState s,
  String day,
  Area area,
  Effort effort,
  List<PracticeRef> taken,
) {
  final free = [
    for (var i = 0; i < area.practices.length; i++)
      if (!taken.contains((area: area.id, practice: i)) &&
          !s.isDone(day, (area: area.id, practice: i)))
        i,
  ];
  if (free.isEmpty) return null;
  int distance(int i) => (area.practices[i].effort.index - effort.index).abs();
  final yesterday = addDays(day, -1);
  free.sort((a, b) {
    var c = distance(a).compareTo(distance(b));
    if (c == 0) {
      int repeat(int i) =>
          s.isDone(yesterday, (area: area.id, practice: i)) ? 1 : 0;
      c = repeat(a).compareTo(repeat(b));
    }
    return c != 0
        ? c
        : stableHash(
            '${s.seed}|$day|${area.id}|$a',
          ).compareTo(stableHash('${s.seed}|$day|${area.id}|$b'));
  });
  return free.first;
}
