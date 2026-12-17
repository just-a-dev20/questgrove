import 'catalog.dart';
import 'days.dart';

/// All numbers of the game in one place.
abstract final class Rules {
  static const questXp = {Effort.easy: 30, Effort.medium: 50, Effort.hard: 80};

  /// A practice outside the daily quests.
  static const extraXp = 15;
  static const maxExtraPerDay = 10;

  /// How often a practice must be done for each skill of its branch.
  static const tierCounts = [1, 3, 7, 15, 30];
  static const tierXp = [10, 20, 40, 80, 150];

  static const milestoneXp = [100, 150, 250];

  /// Skills an area needs before its milestones open.
  static const milestoneNeeds = [0, 4, 10];

  static const weeklyXp = 150;
  static const questsPerDay = 3;
  static const maxAreas = 12;
  static const luckyFactor = 2;
  static const boostFactor = 2;
  static const boostQuests = 3;
  static const startShields = 1;
  static const maxShields = 3;

  static bool isLuckyDay(String seed, String day) =>
      stableHash('$seed|lucky|$day') % 12 == 0;

  static int levelCost(int level) => 80 + 30 * (level - 1);
  static int areaLevelCost(int level) => 40 + 20 * (level - 1);

  static Loc weeklyChallenge(String week) {
    final n = daysBetween('2024-01-01', mondayOfWeek(week)) ~/ 7;
    return weeklyChallenges[n % weeklyChallenges.length];
  }
}

/// Level, XP inside the level, and XP the level needs.
typedef LevelInfo = ({int level, int into, int need});

LevelInfo levelFor(int xp, int Function(int) cost) {
  var level = 1, rest = xp;
  while (rest >= cost(level)) {
    rest -= cost(level);
    level++;
  }
  return (level: level, into: rest, need: cost(level));
}

const _ranks = [
  (1, Loc('Seed', 'Samen')),
  (5, Loc('Seedling', 'Keimling')),
  (10, Loc('Sapling', 'Setzling')),
  (15, Loc('Young Tree', 'Jungbaum')),
  (20, Loc('Strong Tree', 'Starker Baum')),
  (30, Loc('Ancient Tree', 'Uralter Baum')),
  (40, Loc('Keeper of the Grove', 'Hüter des Hains')),
  (50, Loc('Legend of the Grove', 'Legende des Hains')),
];

Loc rankFor(int level) => _ranks.lastWhere((r) => level >= r.$1).$2;
bool isNewRankAt(int level) => level > 1 && _ranks.any((r) => r.$1 == level);

enum ChestKind { xp, boost, shield, jackpot }

typedef ChestReward = ({ChestKind kind, int xp});

ChestReward chestReward(String seed, String day) {
  final roll = stableHash('$seed|chest|$day') % 100;
  if (roll < 3) return (kind: ChestKind.jackpot, xp: 300);
  if (roll < 20) return (kind: ChestKind.shield, xp: 0);
  if (roll < 45) return (kind: ChestKind.boost, xp: 0);
  return (
    kind: ChestKind.xp,
    xp: 40 + 10 * (stableHash('$seed|chestxp|$day') % 7),
  );
}
