import 'catalog.dart';
import 'days.dart';
import 'engine.dart';
import 'event.dart';
import 'rules.dart';

class Achievement {
  const Achievement(this.id, this.icon, this.name, this.text, this.test);
  final String id;
  final String icon;
  final Loc name;
  final Loc text;
  final bool Function(GameState s, GroveEvent e) test;
}

void unlockAchievements(GameState s, GroveEvent e) {
  for (final a in achievements) {
    if (!s.achievements.containsKey(a.id) && a.test(s, e)) {
      s.achievements[a.id] = e.day;
    }
  }
}

List<Achievement> _steps(
  String id,
  String icon,
  Loc Function(int n) text,
  int Function(GameState s) value,
  Map<int, Loc> steps,
) => [
  for (final MapEntry(key: n, value: name) in steps.entries)
    Achievement('${id}_$n', icon, name, text(n), (s, _) => value(s) >= n),
];

int _maxAreaLevel(GameState s) =>
    s.progress.values.fold(0, (m, p) => p.level > m ? p.level : m);

int _fullBranches(GameState s) => s.progress.values.fold(
  0,
  (n, p) => n + p.counts.where((c) => c >= Rules.tierCounts.last).length,
);

int _fullAreas(GameState s) => s.progress.entries
    .where((e) => e.value.skills == skillCount(s.areas[e.key]!))
    .length;

bool _acted(GroveEvent e) =>
    e.type == GroveEvent.practice ||
    e.type == GroveEvent.milestone ||
    e.type == GroveEvent.weekly;

bool _activeOn(GameState s, String day) =>
    s.days[day]?.done.isNotEmpty ?? false;

final List<Achievement> achievements = [
  ..._steps(
    'streak',
    'fire',
    (n) =>
        Loc('Reach a streak of $n days.', 'Erreiche eine Serie von $n Tagen.'),
    (s) => s.bestStreak,
    const {
      3: Loc('Taking Root', 'Wurzeln schlagen'),
      7: Loc('One Full Week', 'Eine ganze Woche'),
      14: Loc('Fortnight', 'Zwei Wochen'),
      30: Loc('Moon Cycle', 'Ein Mondzyklus'),
      50: Loc('Half a Hundred', 'Halbes Hundert'),
      75: Loc('Season Change', 'Jahreszeitenwechsel'),
      100: Loc('Three Digits', 'Dreistellig'),
      200: Loc('Unshakeable', 'Unerschütterlich'),
      365: Loc('Growth Ring', 'Ein Jahresring'),
    },
  ),
  ..._steps(
    'level',
    'star',
    (n) => Loc('Reach level $n.', 'Erreiche Level $n.'),
    (s) => s.level.level,
    const {
      5: Loc('First Shoots', 'Erste Triebe'),
      10: Loc('Growing Up', 'Hoch hinaus'),
      15: Loc('Solid Trunk', 'Fester Stamm'),
      20: Loc('Broad Crown', 'Breite Krone'),
      30: Loc('Landmark', 'Wahrzeichen'),
      40: Loc('Above the Canopy', 'Über den Wipfeln'),
      50: Loc('Legend', 'Legende'),
    },
  ),
  ..._steps(
    'practice',
    'check',
    (n) => n == 1
        ? const Loc('Do your first practice.', 'Schließe deine erste Übung ab.')
        : Loc('Do $n practices.', 'Schließe $n Übungen ab.'),
    (s) => s.practices,
    const {
      1: Loc('Day One', 'Tag eins'),
      10: Loc('Warmed Up', 'Warmgelaufen'),
      50: Loc('In the Flow', 'Im Fluss'),
      100: Loc('Hundred Deeds', 'Hundert Taten'),
      250: Loc('Second Nature', 'Zweite Natur'),
      500: Loc('Tireless', 'Unermüdlich'),
      1000: Loc('A Thousand Times', 'Tausendmal'),
    },
  ),
  ..._steps(
    'milestone',
    'flag',
    (n) => n == 1
        ? const Loc(
            'Reach your first milestone.',
            'Erreiche deinen ersten Meilenstein.',
          )
        : Loc('Reach $n milestones.', 'Erreiche $n Meilensteine.'),
    (s) => s.milestones,
    const {
      1: Loc('First Blossom', 'Erste Blüte'),
      5: Loc('In Bloom', 'In voller Blüte'),
      10: Loc('Flower Meadow', 'Blumenwiese'),
      20: Loc('Botanical Garden', 'Botanischer Garten'),
    },
  ),
  ..._steps(
    'chest',
    'chest',
    (n) => n == 1
        ? const Loc('Open your first chest.', 'Öffne deine erste Truhe.')
        : Loc('Open $n chests.', 'Öffne $n Truhen.'),
    (s) => s.chests,
    const {
      1: Loc('Curious', 'Neugierig'),
      10: Loc('Collector', 'Sammler'),
      50: Loc('Treasure Chamber', 'Schatzkammer'),
      100: Loc('Dragon Hoard', 'Drachenhort'),
    },
  ),
  ..._steps(
    'perfect',
    'target',
    (n) => n == 1
        ? const Loc(
            'Finish all quests of a day.',
            'Schließe alle Quests eines Tages ab.',
          )
        : Loc(
            'Finish all quests on $n days.',
            'Schließe an $n Tagen alle Quests ab.',
          ),
    (s) => s.perfectDays,
    const {
      1: Loc('Clean Sweep', 'Alles erledigt'),
      7: Loc('Reliable', 'Verlässlich'),
      30: Loc('Clockwork', 'Uhrwerk'),
      100: Loc('Perfectionist', 'Perfektionist'),
    },
  ),
  ..._steps(
    'weekly',
    'crown',
    (n) => n == 1
        ? const Loc(
            'Finish a weekly challenge.',
            'Schließe eine Wochen-Challenge ab.',
          )
        : Loc(
            'Finish $n weekly challenges.',
            'Schließe $n Wochen-Challenges ab.',
          ),
    (s) => s.weeklies.length,
    const {
      1: Loc('Challenger', 'Herausforderer'),
      4: Loc('A Month of Courage', 'Ein mutiger Monat'),
      12: Loc('Adventurer', 'Abenteurer'),
      26: Loc('Half a Year Wild', 'Ein wildes Halbjahr'),
    },
  ),
  ..._steps(
    'arealevel',
    'plant',
    (n) =>
        Loc('Get one area to level $n.', 'Bringe einen Bereich auf Level $n.'),
    _maxAreaLevel,
    const {
      5: Loc('Green Thumb', 'Grüner Daumen'),
      10: Loc('Specialist', 'Spezialist'),
      20: Loc('Master', 'Meisterschaft'),
    },
  ),
  ..._steps(
    'areas',
    'tree',
    (n) => Loc('Tend $n areas at once.', 'Pflege $n Bereiche gleichzeitig.'),
    (s) => s.activeIds.length,
    const {
      3: Loc('Small Grove', 'Kleiner Hain'),
      6: Loc('Mixed Forest', 'Mischwald'),
      12: Loc('Full Forest', 'Voller Wald'),
    },
  ),
  ..._steps(
    'branch',
    'trophy',
    (n) => n == 1
        ? const Loc(
            'Master every skill of a branch.',
            'Meistere alle Skills eines Asts.',
          )
        : Loc('Master $n whole branches.', 'Meistere $n ganze Äste.'),
    _fullBranches,
    const {
      1: Loc('Thirty Times Over', 'Dreißigfach'),
      5: Loc('Strong Branches', 'Starke Äste'),
    },
  ),
  Achievement(
    'area_complete',
    'trophy',
    const Loc('Nothing Left to Grow', 'Ausgewachsen'),
    const Loc(
      'Master every skill of an area.',
      'Meistere alle Skills eines Bereichs.',
    ),
    (s, _) => _fullAreas(s) >= 1,
  ),
  Achievement(
    'jackpot',
    'crown',
    const Loc('Jackpot', 'Jackpot'),
    const Loc('Find the rarest chest.', 'Finde die seltenste Truhe.'),
    (s, _) => s.jackpots >= 1,
  ),
  Achievement(
    'lucky',
    'lucky',
    const Loc('Four-Leaf Clover', 'Vierblättriges Kleeblatt'),
    const Loc(
      'Finish a quest on a lucky day.',
      'Schließe an einem Glückstag eine Quest ab.',
    ),
    (s, _) => s.luckyQuests >= 1,
  ),
  Achievement(
    'shield',
    'shield',
    const Loc('Umbrella', 'Regenschirm'),
    const Loc(
      'A streak shield saves your streak.',
      'Ein Serienschutz rettet deine Serie.',
    ),
    (s, _) => s.shieldsUsed >= 1,
  ),
  Achievement(
    'comeback',
    'plant',
    const Loc('New Spring', 'Neuer Frühling'),
    const Loc(
      'Come back after a break of a week or more.',
      'Komm nach einer Pause von mindestens einer Woche zurück.',
    ),
    (s, _) => s.comebackGap >= 7,
  ),
  Achievement(
    'friday13',
    'lucky',
    const Loc('Black Cat', 'Schwarze Katze'),
    const Loc(
      'Be active on a Friday the 13th.',
      'Sei an einem Freitag, dem 13., aktiv.',
    ),
    (s, e) {
      final d = parseDay(e.day);
      return _acted(e) && d.day == 13 && d.weekday == DateTime.friday;
    },
  ),
  Achievement(
    'leapday',
    'lucky',
    const Loc('Once Every Four Years', 'Alle vier Jahre'),
    const Loc('Be active on 29 February.', 'Sei am 29. Februar aktiv.'),
    (s, e) => _acted(e) && e.day.endsWith('-02-29'),
  ),
  Achievement(
    'newyear',
    'star',
    const Loc('No Hangover', 'Ohne Kater'),
    const Loc('Be active on 1 January.', 'Sei am 1. Januar aktiv.'),
    (s, e) => _acted(e) && e.day.endsWith('-01-01'),
  ),
  Achievement(
    'newyearseve',
    'star',
    const Loc('Last One Standing', 'Bis zum Schluss'),
    const Loc('Be active on 31 December.', 'Sei am 31. Dezember aktiv.'),
    (s, e) => _acted(e) && e.day.endsWith('-12-31'),
  ),
  Achievement(
    'early',
    'sunrise',
    const Loc('Morning Dew', 'Morgentau'),
    const Loc(
      'Be active before 6 in the morning.',
      'Sei vor 6 Uhr morgens aktiv.',
    ),
    (s, e) => _acted(e) && e.hour >= 4 && e.hour < 6,
  ),
  Achievement(
    'night',
    'night',
    const Loc('Night Owl', 'Nachteule'),
    const Loc('Be active after 11 at night.', 'Sei nach 23 Uhr aktiv.'),
    (s, e) => _acted(e) && e.hour == 23,
  ),
  Achievement(
    'fullday',
    'sunrise',
    const Loc('Dawn to Dusk', 'Von früh bis spät'),
    const Loc(
      'Over time, be active in 12 different hours of the day.',
      'Sei mit der Zeit in 12 verschiedenen Stunden des Tages aktiv.',
    ),
    (s, _) => s.activeHours.length >= 12,
  ),
  Achievement(
    'weekend',
    'plant',
    const Loc('Weekend Gardener', 'Wochenendgärtner'),
    const Loc(
      'Practise on both days of a weekend.',
      'Übe an beiden Tagen eines Wochenendes.',
    ),
    (s, e) =>
        e.type == GroveEvent.practice &&
        parseDay(e.day).weekday == DateTime.sunday &&
        _activeOn(s, addDays(e.day, -1)),
  ),
  Achievement(
    'five_a_day',
    'check',
    const Loc('Five a Day', 'Fünf am Tag'),
    const Loc(
      'Do five practices in one day.',
      'Schließe fünf Übungen an einem Tag ab.',
    ),
    (s, e) => s.dayRecord(e.day).done.length >= 5,
  ),
  Achievement(
    'all_rounder',
    'tree',
    const Loc('All-Rounder', 'Allround-Talent'),
    const Loc(
      'Practise in four different areas in one day.',
      'Übe an einem Tag in vier verschiedenen Bereichen.',
    ),
    (s, e) => s.dayRecord(e.day).done.map((r) => r.area).toSet().length >= 4,
  ),
  Achievement(
    'big_day',
    'star',
    const Loc('Growth Spurt', 'Wachstumsschub'),
    const Loc('Earn 500 XP in one day.', 'Sammle 500 XP an einem Tag.'),
    (s, e) => s.dayRecord(e.day).xp >= 500,
  ),
  Achievement(
    'custom',
    'plant',
    const Loc('Own Variety', 'Eigene Züchtung'),
    const Loc('Create your own area.', 'Erstelle einen eigenen Bereich.'),
    (s, _) => s.areas.values.any((a) => a.custom),
  ),
  Achievement(
    'polyglot',
    'language',
    const Loc('Babel', 'Babel'),
    const Loc(
      'Practise two languages in one day.',
      'Übe an einem Tag zwei Sprachen.',
    ),
    (s, e) =>
        s
            .dayRecord(e.day)
            .done
            .where((r) => s.areas[r.area]!.category == 'language')
            .map((r) => r.area)
            .toSet()
            .length >=
        2,
  ),
  Achievement(
    'league_up',
    'up',
    const Loc('Upwards', 'Aufwärts'),
    const Loc('Move up in the weekly league.', 'Steig in der Wochenliga auf.'),
    (s, _) => s.leagueResults.any((r) => r.newTier > r.tier),
  ),
  Achievement(
    'league_first',
    'crown',
    const Loc('Top of the Table', 'Tabellenspitze'),
    const Loc(
      'Finish a league week in first place.',
      'Beende eine Ligawoche auf Platz 1.',
    ),
    (s, _) => s.leagueResults.any((r) => r.rank == 1),
  ),
  Achievement(
    'league_diamond',
    'trophy',
    const Loc('Brilliant Cut', 'Brillantschliff'),
    const Loc('Reach the Diamond League.', 'Erreiche die Diamant-Liga.'),
    (s, _) => s.leagueResults.any((r) => r.newTier == 4),
  ),
];
