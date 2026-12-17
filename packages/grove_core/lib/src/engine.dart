import 'achievements.dart';
import 'catalog.dart';
import 'days.dart';
import 'event.dart';
import 'rules.dart';

typedef PracticeRef = ({String area, int practice});

class LeagueResult {
  const LeagueResult(this.week, this.tier, this.rank, this.size, this.newTier);
  final String week;
  final int tier, rank, size, newTier;
}

class AreaProgress {
  AreaProgress(int practices) : counts = List.filled(practices, 0);
  final List<int> counts;
  final Map<int, String> milestones = {};
  int xp = 0;
  String? lastDay;

  int tiersOf(int practice) =>
      Rules.tierCounts.where((n) => counts[practice] >= n).length;

  int get branchSkills {
    var n = 0;
    for (var i = 0; i < counts.length; i++) {
      n += tiersOf(i);
    }
    return n;
  }

  int get skills => branchSkills + milestones.length;
  int get level => levelFor(xp, Rules.areaLevelCost).level;

  bool milestoneOpen(int i) =>
      (i == 0 || milestones.containsKey(i - 1)) &&
      branchSkills >= Rules.milestoneNeeds[i];
}

int skillCount(Area a) =>
    a.practices.length * Rules.tierCounts.length + a.milestones.length;

class DayRecord {
  List<PracticeRef> quests = [];
  bool planned = false;
  final Set<int> swapped = {};
  final Set<PracticeRef> done = {};
  int extras = 0;
  int xp = 0;
  ChestReward? chest;

  bool get questsDone => quests.isNotEmpty && quests.every(done.contains);
}

/// The game, computed from events by [replay].
class GameState {
  GameState(this.seed);
  final String seed;

  /// Every area the user ever added.
  final Map<String, Area> areas = {};
  final List<String> activeIds = [];
  final Map<String, AreaProgress> progress = {};
  final Map<String, DayRecord> days = {};
  final Map<String, String> achievements = {};
  final Set<String> weeklies = {};
  final List<LeagueResult> leagueResults = [];

  int xp = 0;
  int boostLeft = 0;
  int shields = Rules.startShields;
  int streak = 0;
  int bestStreak = 0;
  String? lastActiveDay;

  // Counters for achievements.
  int practices = 0;
  int milestones = 0;
  int perfectDays = 0;
  int chests = 0;
  int jackpots = 0;
  int shieldsUsed = 0;
  int activeDays = 0;
  int comebackGap = 0;
  int luckyQuests = 0;
  final Set<int> activeHours = {};

  Iterable<Area> get activeAreas => activeIds.map((id) => areas[id]!);
  LevelInfo get level => levelFor(xp, Rules.levelCost);
  DayRecord dayRecord(String day) => days[day] ?? DayRecord();
  bool isDone(String day, PracticeRef r) =>
      days[day]?.done.contains(r) ?? false;
  bool get hasSensitive => areas.values.any((a) => a.sensitive);

  int weekPoints(String week) {
    final monday = mondayOfWeek(week);
    var sum = 0;
    for (var i = 0; i < 7; i++) {
      sum += days[addDays(monday, i)]?.xp ?? 0;
    }
    return sum;
  }

  /// Streak as seen on [today]. Missed days use up shields.
  ({int days, bool secured, int shields}) streakOn(String today) {
    final last = lastActiveDay;
    if (last == null) return (days: 0, secured: false, shields: shields);
    final missed = daysBetween(last, today) - 1;
    if (missed < 0) return (days: streak, secured: true, shields: shields);
    if (missed <= shields) {
      return (days: streak, secured: false, shields: shields - missed);
    }
    return (days: 0, secured: false, shields: shields);
  }
}

/// Computes the state. Events that break a rule have no effect, so a
/// manipulated client cannot gain anything that replaying does not allow.
GameState replay(String seed, Iterable<GroveEvent> events) {
  final undone = {
    for (final e in events)
      if (e.type == GroveEvent.undo) e.data['id'],
  };
  final sorted = [
    for (final e in events)
      if (!undone.contains(e.id)) e,
  ]..sort(GroveEvent.compare);
  final s = GameState(seed);
  for (final e in sorted) {
    if (_apply(s, e)) unlockAchievements(s, e);
  }
  return s;
}

bool _apply(GameState s, GroveEvent e) {
  DayRecord day() => s.days.putIfAbsent(e.day, DayRecord.new);

  void gain(int xp, [AreaProgress? area]) {
    s.xp += xp;
    day().xp += xp;
    if (area != null) area.xp += xp;
  }

  switch (e.type) {
    case GroveEvent.areaAdd:
      final id = e.data['a'];
      if (id is! String || s.activeIds.length >= Rules.maxAreas) return false;
      if (s.activeIds.contains(id)) return false;
      if (!s.areas.containsKey(id)) {
        final Area area;
        if (catalog[id] case final known?) {
          area = known;
        } else {
          try {
            area = Area.customFromJson(id, e.data['def']);
          } on FormatException {
            return false;
          }
        }
        s.areas[id] = area;
        s.progress[id] = AreaProgress(area.practices.length);
      }
      s.activeIds.add(id);
      return true;

    case GroveEvent.areaRemove:
      return s.activeIds.remove(e.data['a']);

    case GroveEvent.plan:
      // The first plan of a day wins, also after a merge of two devices.
      if (day().planned) return false;
      final raw = e.data['q'];
      if (raw is! List || raw.length > Rules.questsPerDay) return false;
      final quests = <PracticeRef>[];
      for (final q in raw) {
        final ref = _ref(s, q);
        if (ref == null || quests.contains(ref)) return false;
        quests.add(ref);
      }
      day()
        ..planned = true
        ..quests = quests;
      return true;

    case GroveEvent.swap:
      final d = day(), i = e.data['i'], ref = _ref(s, e.data);
      if (i is! int || i < 0 || i >= d.quests.length || ref == null) {
        return false;
      }
      if (d.swapped.contains(i) ||
          d.done.contains(d.quests[i]) ||
          d.quests.contains(ref)) {
        return false;
      }
      d.quests[i] = ref;
      d.swapped.add(i);
      return true;

    case GroveEvent.practice:
      final ref = _ref(s, e.data);
      if (ref == null) return false;
      final d = day();
      if (!d.done.add(ref)) return false;
      final p = s.progress[ref.area]!;
      _touch(s, e);
      s.practices++;
      p.lastDay = e.day;
      if (d.quests.contains(ref)) {
        var xp =
            Rules.questXp[s.areas[ref.area]!.practices[ref.practice].effort]!;
        if (Rules.isLuckyDay(s.seed, e.day)) {
          xp *= Rules.luckyFactor;
          s.luckyQuests++;
        }
        if (s.boostLeft > 0) {
          xp *= Rules.boostFactor;
          s.boostLeft--;
        }
        gain(xp, p);
        if (d.questsDone) s.perfectDays++;
      } else if (d.extras < Rules.maxExtraPerDay) {
        d.extras++;
        gain(Rules.extraXp, p);
      }
      final before = p.tiersOf(ref.practice);
      p.counts[ref.practice]++;
      if (p.tiersOf(ref.practice) > before) gain(Rules.tierXp[before], p);
      return true;

    case GroveEvent.milestone:
      final a = e.data['a'], i = e.data['i'];
      final area = s.areas[a], p = s.progress[a];
      if (area == null || p == null || i is! int) return false;
      if (i < 0 || i >= area.milestones.length) return false;
      if (p.milestones.containsKey(i) || !p.milestoneOpen(i)) return false;
      p.milestones[i] = e.day;
      _touch(s, e);
      s.milestones++;
      p.lastDay = e.day;
      gain(Rules.milestoneXp[i], p);
      return true;

    case GroveEvent.weekly:
      if (!s.weeklies.add(weekOfDay(e.day))) return false;
      _touch(s, e);
      gain(Rules.weeklyXp);
      return true;

    case GroveEvent.chest:
      final d = day();
      if (d.chest != null || !d.questsDone) return false;
      final reward = chestReward(s.seed, e.day);
      d.chest = reward;
      s.chests++;
      switch (reward.kind) {
        case ChestKind.xp:
          gain(reward.xp);
        case ChestKind.jackpot:
          s.jackpots++;
          gain(reward.xp);
        case ChestKind.boost:
          s.boostLeft += Rules.boostQuests;
        case ChestKind.shield:
          if (s.shields < Rules.maxShields) s.shields++;
      }
      return true;

    case GroveEvent.league:
      final d = e.data;
      if (d case {
        'week': final String week,
        'tier': final int tier,
        'rank': final int rank,
        'size': final int size,
        'newTier': final int newTier,
      }) {
        if (s.leagueResults.any((r) => r.week == week)) return false;
        s.leagueResults.add(LeagueResult(week, tier, rank, size, newTier));
        return true;
      }
      return false;
  }
  return false;
}

PracticeRef? _ref(GameState s, Object? raw) {
  if (raw is! Map) return null;
  final a = raw['a'], p = raw['p'];
  if (a is! String || p is! int) return null;
  final area = s.areas[a];
  if (area == null || p < 0 || p >= area.practices.length) return null;
  return (area: a, practice: p);
}

/// Whether [e] names an area about health or belief. [areas] adds the custom
/// areas of the user to those of the catalog.
bool isSensitiveEvent(GroveEvent e, [Map<String, Area> areas = const {}]) {
  bool sensitive(Object? a) => (catalog[a] ?? areas[a])?.sensitive ?? false;
  final def = e.data['def'], quests = e.data['q'];
  return sensitive(e.data['a']) ||
      (def is Map && def['sensitive'] == true) ||
      (quests is List && quests.any((q) => q is Map && sensitive(q['a'])));
}

/// Marks [e] as activity and moves the streak on.
void _touch(GameState s, GroveEvent e) {
  s.activeHours.add(e.hour);
  final last = s.lastActiveDay;
  if (last == e.day) return;
  s.activeDays++;
  if (last == null) {
    s.streak = 1;
  } else {
    final missed = daysBetween(last, e.day) - 1;
    if (missed <= s.shields) {
      s.shields -= missed;
      s.shieldsUsed += missed;
      s.streak++;
    } else {
      if (missed > s.comebackGap) s.comebackGap = missed;
      s.streak = 1;
    }
  }
  if (s.streak > s.bestStreak) s.bestStreak = s.streak;
  s.lastActiveDay = e.day;
}
