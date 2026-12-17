import 'package:grove_core/grove_core.dart';
import 'package:test/test.dart';

var _n = 0;
GroveEvent ev(
  String type,
  String day, [
  Map<String, dynamic> data = const {},
  int hour = 12,
]) {
  _n++;
  return GroveEvent(
    id: 'event_${_n.toString().padLeft(6, '0')}',
    type: type,
    day: day,
    ts: _n,
    hour: hour,
    data: data,
  );
}

GroveEvent add(String area, String day) => ev('area_add', day, {'a': area});
GroveEvent doIt(String day, String area, int p) =>
    ev('practice', day, {'a': area, 'p': p});
GroveEvent plan(String day, List<(String, int)> q) => ev('plan', day, {
  'q': [
    for (final (a, p) in q) {'a': a, 'p': p},
  ],
});

String dayWhere(bool Function(String day) test) {
  var d = '2026-01-05';
  while (!test(d)) {
    d = addDays(d, 1);
  }
  return d;
}

void main() {
  const seed = 'seed';
  final plain = dayWhere((d) => !Rules.isLuckyDay(seed, d));

  test('catalog is complete in both languages', () {
    expect(catalog.length, greaterThan(100));
    for (final a in catalog.values) {
      expect(a.practices, hasLength(5), reason: a.id);
      expect(a.milestones, hasLength(3), reason: a.id);
      expect(categories, contains(a.category), reason: a.id);
      for (final t in [
        a.name,
        ...a.practices.map((p) => p.text),
        ...a.milestones,
      ]) {
        expect(t.en, isNotEmpty);
        expect(t.de, isNotEmpty);
        expect('${t.en}${t.de}', isNot(contains(RegExp(r'[{}|#]'))));
        expect(t.de.length, lessThanOrEqualTo(Area.maxText));
      }
    }
    expect(
      achievements.map((a) => a.id).toSet(),
      hasLength(achievements.length),
    );
    expect(achievements.length, greaterThan(60));
  });

  test('ISO weeks and the league week', () {
    expect(weekOfDay('2026-12-16'), '2026-W51');
    expect(weekOfDay('2027-01-03'), '2026-W53');
    expect(weekOfDay('2027-01-04'), '2027-W01');
    expect(mondayOfWeek('2026-W53'), '2026-12-28');
    expect(leagueWeekAt(DateTime.utc(2026, 12, 21, 11)), '2026-W51');
    expect(leagueWeekAt(DateTime.utc(2026, 12, 21, 12)), '2026-W52');
    expect(leagueWeekEnd('2026-W51'), DateTime.utc(2026, 12, 21, 12));
  });

  test('quest XP, extra XP and first skill', () {
    final s = replay(seed, [
      add('running', plain),
      plan(plain, [('running', 2)]),
      doIt(plain, 'running', 2),
      doIt(plain, 'running', 2),
      doIt(plain, 'running', 0),
    ]);
    // Quest 50 + first tier 10, extra 15 + first tier 10; the repeat is void.
    expect(s.xp, 85);
    expect(s.progress['running']!.skills, 2);
    expect(s.perfectDays, 1);
  });

  test('a chest needs all quests and opens once', () {
    final start = [
      add('running', plain),
      plan(plain, [('running', 0), ('running', 1)]),
      doIt(plain, 'running', 0),
    ];
    expect(replay(seed, [...start, ev('chest', plain)]).chests, 0);
    final s = replay(seed, [
      ...start,
      doIt(plain, 'running', 1),
      ev('chest', plain),
      ev('chest', plain),
    ]);
    expect(s.chests, 1);
  });

  test('shields bridge missed days, then the streak restarts', () {
    final base = [
      add('running', '2026-03-01'),
      doIt('2026-03-01', 'running', 0),
      doIt('2026-03-02', 'running', 0),
    ];
    final s = replay(seed, base);
    expect(s.streakOn('2026-03-02'), (days: 2, secured: true, shields: 1));
    expect(s.streakOn('2026-03-03'), (days: 2, secured: false, shields: 1));
    expect(s.streakOn('2026-03-04'), (days: 2, secured: false, shields: 0));
    expect(s.streakOn('2026-03-05').days, 0);
    final saved = replay(seed, [...base, doIt('2026-03-04', 'running', 0)]);
    expect((saved.streak, saved.shields), (3, 0));
    final lost = replay(seed, [...base, doIt('2026-03-05', 'running', 0)]);
    expect((lost.streak, lost.bestStreak, lost.shields), (1, 2, 1));
  });

  test('merging two devices does not depend on order', () {
    final shared = [add('running', plain), add('guitar', plain)];
    final a = [
      plan(plain, [('running', 0)]),
      doIt(plain, 'running', 0),
    ];
    final b = [
      plan(plain, [('guitar', 0)]),
      doIt(plain, 'guitar', 0),
    ];
    final one = replay(seed, [...shared, ...a, ...b]);
    final two = replay(seed, [...b, ...a, ...shared].reversed);
    final three = replay(seed, [...b, ...shared, ...a]);
    expect({one.xp, two.xp, three.xp}, hasLength(1));
    expect(one.dayRecord(plain).quests.single.area, 'running');
    expect(one.practices, 2);
  });

  test('undo takes back XP and streak', () {
    final p = doIt(plain, 'running', 0);
    final s = replay(seed, [
      add('running', plain),
      p,
      ev('undo', plain, {'id': p.id}),
    ]);
    expect((s.xp, s.streak, s.practices), (0, 0, 0));
  });

  test('invalid events have no effect', () {
    final s = replay(seed, [
      add('running', plain),
      add('unknown', plain),
      doIt(plain, 'running', 9),
      doIt(plain, 'guitar', 0),
      ev('milestone', plain, {'a': 'running', 'i': 2}),
      ev('chest', plain),
      ev('plan', plain, {'q': 'x'}),
      ev('area_add', plain, {
        'a': 'c_test',
        'def': {'name': 'X'},
      }),
    ]);
    expect(s.xp, 0);
    expect(s.activeIds, ['running']);
    expect(
      () => GroveEvent.fromJson({
        'id': 'abcdefgh',
        'type': 'practice',
        'day': '2026-02-30',
        'ts': 1,
      }),
      throwsFormatException,
    );
  });

  test('milestones open in order and with enough skills', () {
    GroveEvent m(int i) => ev('milestone', plain, {'a': 'running', 'i': i});
    expect(replay(seed, [add('running', plain), m(1)]).milestones, 0);
    final s = replay(seed, [
      add('running', plain),
      m(0),
      for (var p = 0; p < 4; p++) doIt(plain, 'running', p),
      m(1),
      m(2),
    ]);
    expect(s.progress['running']!.milestones.keys, [0, 1]);
  });

  test('planner gives three different quests and can swap', () {
    for (final ids in [
      ['running'],
      ['running', 'guitar'],
      ['running', 'guitar', 'spanish', 'money'],
    ]) {
      final s = replay(seed, [for (final a in ids) add(a, plain)]);
      for (final pace in Pace.values) {
        final q = planQuests(s, plain, pace);
        expect(q.toSet(), hasLength(3));
        final other = swapQuest(s, plain, q, q.first);
        if (other != null) expect(q, isNot(contains(other)));
      }
    }
  });

  test('custom areas survive a round trip and are validated', () {
    final area = Area.custom(
      id: 'c_lisbon',
      name: ' Move to  Lisbon ',
      practices: [
        ('Read', Effort.easy),
        ('Call', Effort.medium),
        ('Visit', Effort.hard),
      ],
      milestones: ['Arrive'],
    );
    final back = Area.customFromJson('c_lisbon', area.customToJson());
    expect(back.name.de, 'Move to Lisbon');
    expect(skillCount(back), 16);
    final s = replay(seed, [
      ev('area_add', plain, {'a': 'c_lisbon', 'def': area.customToJson()}),
      doIt(plain, 'c_lisbon', 2),
    ]);
    expect(s.practices, 1);
    expect(s.achievements, contains('custom'));
    expect(
      () => Area.customFromJson('c_lisbon', {'name': 'x' * 41}),
      throwsFormatException,
    );
  });

  test('chest odds stay close to the plan', () {
    final kinds = [
      for (var i = 0; i < 20000; i++) chestReward('s$i', '2026-01-01').kind,
    ];
    double share(ChestKind k) => kinds.where((x) => x == k).length / 20000;
    expect(share(ChestKind.jackpot), closeTo(.03, .01));
    expect(share(ChestKind.shield), closeTo(.17, .02));
    expect(share(ChestKind.boost), closeTo(.25, .02));
  });
}
