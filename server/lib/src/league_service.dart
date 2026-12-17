import 'dart:convert';
import 'dart:math';

import 'package:grove_core/grove_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'api_error.dart';
import 'store.dart';

const _botNames = [
  'Moss',
  'Fern',
  'Pebble',
  'Willow',
  'Juniper',
  'Bramble',
  'Acorn',
  'Clover',
  'Hazel',
  'Thistle',
  'Reed',
  'Maple',
  'Sorrel',
  'Linden',
  'Nettle',
  'Aspen',
]; //
const _botGoals = [250, 450, 700, 950, 1200];

/// Groups with fewer players are filled with bots up to this size.
const minGroupSize = 10;
const reportsToHide = 3;

class LeagueService {
  LeagueService(this.db, this.now, {required this.bots, Random? random})
    : _random = random ?? Random();
  final Database db;
  final DateTime Function() now;
  final bool bots;
  final Random _random;

  String get week => leagueWeekAt(now());

  /// Puts the user into a group of the current week, or updates the points.
  void update(String userId, GameState Function() state) {
    closeFinishedWeeks();
    final points = state().weekPoints(week);
    final member = _memberId(userId);
    if (member != null) {
      db.execute('UPDATE league_members SET points = ? WHERE id = ?', [
        points,
        member,
      ]);
      return;
    }
    db.transaction(() {
      final tier =
          db.select('SELECT league_tier t FROM users WHERE id = ?', [
                userId,
              ]).first['t']
              as int;
      final open = db.select(
        '''SELECT g.id FROM league_groups g
           WHERE g.week = ? AND g.tier = ? AND g.closed = 0 AND
             (SELECT COUNT(*) FROM league_members m
              WHERE m.group_id = g.id AND m.user_id IS NOT NULL) < ?
           ORDER BY g.id LIMIT 1''',
        [week, tier, leagueGroupSize],
      );
      final int group;
      if (open.isEmpty) {
        db.execute('INSERT INTO league_groups (week, tier) VALUES (?, ?)', [
          week,
          tier,
        ]);
        group = db.lastInsertRowId;
        if (bots) _addBots(group, tier);
      } else {
        group = open.first['id'] as int;
      }
      db.execute(
        'INSERT INTO league_members (group_id, user_id, points) VALUES (?, ?, ?)',
        [group, userId, points],
      );
      // A real player takes the place of a bot.
      db.execute(
        '''DELETE FROM league_members WHERE id = (
             SELECT id FROM league_members
             WHERE group_id = ?1 AND user_id IS NULL ORDER BY points LIMIT 1)
           AND (SELECT COUNT(*) FROM league_members WHERE group_id = ?1) > ?2''',
        [group, minGroupSize],
      );
    });
  }

  void _addBots(int group, int tier) {
    final names = _botNames.toList()..shuffle(_random);
    for (final name in names.take(minGroupSize)) {
      final goal = _botGoals[tier] * (.35 + _random.nextDouble());
      db.execute(
        'INSERT INTO league_members (group_id, bot_name, points) VALUES (?, ?, ?)',
        [group, name, (goal / 5).round() * 5],
      );
    }
  }

  bool isMember(String userId) => _memberId(userId) != null;

  int? _memberId(String userId) {
    final rows = db.select(
      '''SELECT m.id FROM league_members m
         JOIN league_groups g ON g.id = m.group_id
         WHERE m.user_id = ? AND g.week = ? AND g.closed = 0''',
      [userId, week],
    );
    return rows.isEmpty ? null : rows.first['id'] as int;
  }

  /// Members of a group, best first. [progress] is the share of the week that
  /// is over; bots reach their goal at its end.
  List<({int id, String? userId, String? name, bool hidden, int points})>
  _standing(int group, double progress) {
    final rows = [
      for (final r in db.select(
        '''SELECT m.id, m.user_id, m.bot_name, m.points, u.name, u.show_name,
             u.name_hidden
           FROM league_members m LEFT JOIN users u ON u.id = m.user_id
           WHERE m.group_id = ?''',
        [group],
      ))
        (
          id: r['id'] as int,
          userId: r['user_id'] as String?,
          name: (r['bot_name'] ?? r['name']) as String?,
          hidden:
              r['user_id'] != null &&
              (r['show_name'] == 0 || r['name_hidden'] == 1),
          points: r['user_id'] != null
              ? r['points'] as int
              : ((r['points'] as int) * progress / 5).floor() * 5,
        ),
    ];
    // On equal points a real player is ahead of a bot.
    return rows..sort((a, b) {
      var c = b.points.compareTo(a.points);
      if (c == 0) {
        c = (a.userId == null ? 1 : 0).compareTo(b.userId == null ? 1 : 0);
      }
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  }

  Map<String, dynamic> view(String userId) {
    final row = db
        .select(
          '''SELECT g.id, g.tier FROM league_members m
         JOIN league_groups g ON g.id = m.group_id
         WHERE m.user_id = ? AND g.week = ? AND g.closed = 0''',
          [userId, week],
        )
        .first;
    final end = leagueWeekEnd(week);
    final left = end.difference(now().toUtc()).inMinutes / (7 * 24 * 60);
    final members = _standing(
      row['id'] as int,
      (1 - left).clamp(0, 1).toDouble(),
    );
    return {
      'week': week,
      'endsAt': end.millisecondsSinceEpoch,
      'tier': row['tier'],
      'zone': leagueZone(members.length),
      'members': [
        for (final m in members)
          {
            'id': m.id,
            'name': m.hidden ? null : m.name,
            'points': m.points,
            if (m.userId == null) 'bot': true,
            if (m.userId == userId) 'you': true,
          },
      ],
    };
  }

  /// Reports the name of another player in the same group.
  void report(String userId, int memberId) {
    final rows = db.select(
      '''SELECT other.user_id FROM league_members other
         JOIN league_members me ON me.group_id = other.group_id
         WHERE other.id = ? AND me.user_id = ?
           AND other.user_id IS NOT NULL AND other.user_id <> me.user_id''',
      [memberId, userId],
    );
    if (rows.isEmpty) throw const ApiError(404, 'not_found');
    final target = rows.first['user_id'];
    db
      ..execute('INSERT OR IGNORE INTO name_reports VALUES (?, ?, ?)', [
        target,
        userId,
        now().millisecondsSinceEpoch,
      ])
      ..execute(
        '''UPDATE users SET name_hidden = 1 WHERE id = ?1 AND
             (SELECT COUNT(*) FROM name_reports WHERE user_id = ?1) >= ?2''',
        [target, reportsToHide],
      );
  }

  /// Ranks every finished week and moves players between the leagues.
  void closeFinishedWeeks() {
    final open = db.select(
      'SELECT id, week, tier FROM league_groups WHERE closed = 0 AND week < ?',
      [week],
    );
    if (open.isEmpty) return;
    db.transaction(() {
      for (final g in open) {
        final group = g['id'] as int, tier = g['tier'] as int;
        final endedWeek = g['week'] as String;
        final members = _standing(group, 1);
        final size = members.length, zone = leagueZone(size);
        for (final (i, m) in members.indexed) {
          if (m.userId == null) continue;
          final rank = i + 1;
          var next = tier;
          if (rank <= zone && m.points > 0 && tier < leagueTiers.length - 1) {
            next++;
          } else if (rank > size - zone && tier > 0) {
            next--;
          }
          final event = GroveEvent(
            id: 'league_$endedWeek',
            type: GroveEvent.league,
            day: addDays(mondayOfWeek(endedWeek), 6),
            ts: leagueWeekEnd(endedWeek).millisecondsSinceEpoch,
            data: {
              'week': endedWeek,
              'tier': tier,
              'rank': rank,
              'size': size,
              'newTier': next,
            },
          );
          db
            ..execute('UPDATE users SET league_tier = ? WHERE id = ?', [
              next,
              m.userId,
            ])
            ..execute(
              'INSERT OR IGNORE INTO events (user_id, id, body) VALUES (?, ?, ?)',
              [m.userId, event.id, jsonEncode(event.toJson())],
            );
        }
        db.execute('UPDATE league_groups SET closed = 1 WHERE id = ?', [group]);
      }
    });
  }
}
