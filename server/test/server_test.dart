import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:grove_core/grove_core.dart';
import 'package:grove_server/grove_server.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';

/// One device that talks to the real HTTP server.
class Device {
  Device(this.base, [this.token]);
  final Uri base;
  String? token;
  int cursor = 0;
  final Map<String, GroveEvent> events = {};

  Future<(int, Map<String, dynamic>)> call(
    String method,
    String path, [
    Object? body,
  ]) async {
    final r = http.Request(method, base.resolve(path));
    if (token != null) r.headers['authorization'] = 'Bearer $token';
    if (body != null) r.body = jsonEncode(body);
    final res = await http.Response.fromStream(await r.send());
    return (res.statusCode, jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<(int, Map<String, dynamic>)> signup(
    String email, {
    bool sensitive = false,
  }) async {
    final (status, body) = await call('POST', '/v1/auth/signup', {
      'email': email,
      'password': 'correct horse',
      'name': email.split('@').first,
      'seed': 'seed-$email',
      'sensitiveOk': sensitive,
    });
    token = body['token'] as String?;
    return (status, body);
  }

  Future<(int, Map<String, dynamic>)> sync([
    List<GroveEvent> add = const [],
    Map<String, dynamic>? profile,
  ]) async {
    for (final e in add) {
      events[e.id] = e;
    }
    final (status, body) = await call('POST', '/v1/sync', {
      'cursor': cursor,
      'events': [for (final e in add) e.toJson()],
      'profile': ?profile,
    });
    if (status == 200) {
      cursor = body['cursor'] as int;
      for (final e in body['events'] as List) {
        final x = GroveEvent.fromJson(e as Map<String, dynamic>);
        events[x.id] = x;
      }
    }
    return (status, body);
  }

  GameState state(String seed) => replay(seed, events.values);
}

void main() {
  late DateTime clock;
  late Directory dir;
  late GroveServer grove;
  late HttpServer server;
  late Uri base;
  late List<(String, String)> mails;
  late http.Response Function(http.Request) openRouter;
  var n = 0;

  GroveEvent ev(String type, String day, [Map<String, dynamic>? data]) {
    n++;
    return GroveEvent(
      id: 'testevent_$n',
      type: type,
      day: day,
      ts: n,
      data: data ?? const {},
    );
  }

  Future<void> start(Config config) async {
    grove = GroveServer(
      config,
      now: () => clock,
      random: Random(1),
      client: MockClient((r) async => openRouter(r)),
      sendMail: (to, subject, _) async => mails.add((to, subject)),
    );
    server = await io.serve(grove.handler, InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}');
  }

  Future<void> stop() async {
    await server.close(force: true);
    grove.close();
  }

  Config config({bool bots = false, String? key}) => Config(
    databasePath: '${dir.path}/grove.db',
    leagueBots: bots,
    openRouterKey: key,
    aiPerUserPerDay: 2,
  );

  setUp(() async {
    clock = DateTime.utc(2026, 12, 16, 12);
    mails = [];
    openRouter = (_) => http.Response('{}', 500);
    dir = Directory.systemTemp.createTempSync('grove');
    await start(config());
  });
  tearDown(() async {
    await stop();
    dir.deleteSync(recursive: true);
  });

  const day = '2026-12-16';
  List<GroveEvent> practice(String area, List<int> ps, [String on = day]) => [
    ev('area_add', on, {'a': area}),
    for (final p in ps) ev('practice', on, {'a': area, 'p': p}),
  ];

  test('sign up, sign in, sign out', () async {
    final a = Device(base);
    expect((await a.signup('ada@example.org')).$1, 201);
    expect((await Device(base).signup('ADA@example.org')).$1, 409);
    final (bad, _) = await Device(base).call('POST', '/v1/auth/login', {
      'email': 'ada@example.org',
      'password': 'wrong horse',
    });
    expect(bad, 401);
    final (ok, body) = await Device(base).call('POST', '/v1/auth/login', {
      'email': 'ada@example.org',
      'password': 'correct horse',
    });
    expect(ok, 200);
    expect(body['seed'], 'seed-ada@example.org');
    expect(jsonEncode(body), isNot(contains('argon2')));
    expect((await a.sync()).$1, 200);
    await a.call('POST', '/v1/auth/logout');
    expect((await a.sync()).$1, 401);
    expect((await Device(base).sync()).$1, 401);
    expect((await Device(base, 'nonsense').sync()).$1, 401);
  });

  test('sessions expire and sign-in attempts are limited', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    clock = clock.add(const Duration(days: 91));
    expect((await a.sync()).$1, 401);
    final results = [
      for (var i = 0; i < 11; i++)
        (await Device(base).call('POST', '/v1/auth/login', {
          'email': 'ada@example.org',
          'password': 'wrong horse',
        })).$1,
    ];
    expect(results.take(10), everyElement(401));
    expect(results.last, 429);
  });

  test('two devices merge, also when both worked offline', () async {
    final phone = Device(base);
    final (_, account) = await phone.signup('ada@example.org');
    final seed = account['seed'] as String;
    await phone.sync(practice('running', [0]));
    final tablet = Device(base, phone.token);
    await tablet.sync();
    expect(tablet.state(seed).xp, phone.state(seed).xp);

    // The same day is planned differently on both devices.
    await phone.sync([
      ev('plan', day, {
        'q': [
          {'a': 'running', 'p': 1},
        ],
      }),
      ev('practice', day, {'a': 'running', 'p': 1}),
    ]);
    await tablet.sync([
      ev('plan', day, {
        'q': [
          {'a': 'running', 'p': 2},
        ],
      }),
      ev('practice', day, {'a': 'running', 'p': 2}),
    ]);
    await phone.sync();
    final a = phone.state(seed), b = tablet.state(seed);
    expect(a.practices, 3);
    expect((a.xp, a.practices), (b.xp, b.practices));
    expect(a.dayRecord(day).quests, b.dayRecord(day).quests);
  });

  test('the newest profile wins', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    Map<String, dynamic> profile(String name, int at) => {
      'name': name,
      'pace': 'bold',
      'goals': '',
      'showName': true,
      'at': at,
    };
    await a.sync([], profile('New', 200));
    final (_, body) = await a.sync([], profile('Old', 100));
    expect((body['profile'] as Map)['name'], 'New');
  });

  test('bad, future and server-only events are rejected', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    final (status, body) = await a.call('POST', '/v1/sync', {
      'cursor': 0,
      'events': [
        ev('practice', '2026-12-25', {'a': 'running', 'p': 0}).toJson(),
        ev('league', day, {'week': '2026-W50'}).toJson(),
        {'id': 'x'},
        ev('area_add', day, {'a': 'running', 'junk': 'x' * 5000}).toJson(),
        ev('area_add', day, {'a': 'running'}).toJson(),
      ],
    });
    expect(status, 200);
    expect(body['rejected'], hasLength(4));
    expect(body['events'], hasLength(1));
  });

  test('users never see or change the data of others', () async {
    final a = Device(base), b = Device(base);
    await a.signup('ada@example.org');
    await b.signup('bob@example.org');
    final mine = practice('running', [0]);
    await a.sync(mine);
    final (_, seen) = await b.sync();
    expect(seen['events'], isEmpty);
    // The same event id in another account stays separate.
    await b.sync([mine.first]);
    final (_, export) = await b.call('GET', '/v1/me/export');
    expect(export['events'], hasLength(1));
    expect(jsonEncode(export), isNot(contains('ada')));
    expect(
      (await b.call('DELETE', '/v1/me', {'password': 'wrong horse'})).$1,
      403,
    );
    expect((await a.sync()).$1, 200);
  });

  test('sensitive areas need consent, withdrawing it deletes them', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    final events = practice('smoke_free', [0]);
    final (status, body) = await a.sync(events);
    expect((status, body['error']), (409, 'sensitive_consent'));
    await a.call('PUT', '/v1/me/consent', {'sensitive': true});
    expect((await a.sync(events)).$1, 200);
    await a.call('PUT', '/v1/me/consent', {'sensitive': false});
    final (_, export) = await a.call('GET', '/v1/me/export');
    expect(export['events'], isEmpty);
    final points = grove.db.select('SELECT points FROM league_members');
    expect(points.single['points'], 0);
    final (coach, _) = await a.call('POST', '/v1/coach', {'sensitive': true});
    expect(coach, 409);
  });

  test('deleting an account removes everything', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    await a.sync(practice('running', [0, 1]));
    await a.call('GET', '/v1/league');
    expect(
      (await a.call('DELETE', '/v1/me', {'password': 'correct horse'})).$1,
      200,
    );
    for (final t in ['users', 'sessions', 'events', 'league_members']) {
      expect(grove.db.select('SELECT * FROM $t'), isEmpty, reason: t);
    }
    expect((await a.sync()).$1, 401);
  });

  test('data survives a restart', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    await a.sync(practice('running', [0, 1]));
    await stop();
    await start(config());
    final again = Device(base, a.token);
    expect((await again.sync()).$1, 200);
    expect(again.events, hasLength(3));
  });

  test('password reset by mail', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    final d = Device(base);
    expect(
      (await d.call('POST', '/v1/auth/reset-request', {
        'email': 'nobody@example.org',
      })).$1,
      200,
    );
    await d.call('POST', '/v1/auth/reset-request', {
      'email': 'ada@example.org',
    });
    expect(mails.single.$1, 'ada@example.org');
    final code = mails.single.$2.split(' ').last;
    Future<int> reset(String code) async => (await d.call(
      'POST',
      '/v1/auth/reset',
      {'email': 'ada@example.org', 'code': code, 'password': 'battery staple'},
    )).$1;
    expect(await reset(code == '000000' ? '111111' : '000000'), 400);
    expect(await reset(code), 200);
    expect(await reset(code), 400);
    expect((await a.sync()).$1, 401);
    final (login, _) = await d.call('POST', '/v1/auth/login', {
      'email': 'ada@example.org',
      'password': 'battery staple',
    });
    expect(login, 200);
  });

  test('league: ranking, week change, promotion and relegation', () async {
    final players = <Device>[];
    for (var i = 0; i < 6; i++) {
      final d = Device(base);
      await d.signup('p$i@example.org');
      await d.sync(practice('running', [for (var p = 0; p < i; p++) p]));
      players.add(d);
    }
    final (_, before) = await players[0].call('GET', '/v1/league');
    final members = before['members'] as List;
    expect(members, hasLength(6));
    expect((members.first as Map)['name'], 'p5');
    expect((members.last as Map)['you'], true);
    expect(before['zone'], 2);

    // Whoever takes back the only practice loses the points for all to see.
    final only = players[1].events.values.last;
    await players[1].sync([
      ev('undo', day, {'id': only.id}),
    ]);
    final (_, undone) = await players[0].call('GET', '/v1/league');
    final p1 = (undone['members'] as List).cast<Map<String, dynamic>>().where(
      (m) => m['name'] == 'p1',
    );
    expect(p1.single['points'], 0);

    // Sunday evening west of Greenwich still counts on Monday morning UTC.
    clock = DateTime.utc(2026, 12, 21, 11);
    await players[0].sync([
      for (var p = 0; p < 5; p++)
        ev('practice', '2026-12-20', {'a': 'running', 'p': p}),
      ev('practice', '2026-12-19', {'a': 'running', 'p': 0}),
    ]);

    clock = DateTime.utc(2026, 12, 21, 13);
    final (_, after) = await players[0].call('GET', '/v1/league');
    expect((after['week'], after['tier']), ('2026-W52', 1));
    final (_, low) = await players[1].call('GET', '/v1/league');
    expect(low['tier'], 0);
    await players[0].sync();
    final result = players[0].state('seed-p0@example.org').leagueResults.single;
    expect((result.rank, result.size, result.newTier), (1, 6, 1));

    // Alone and without points there is nothing to win in the next week.
    clock = DateTime.utc(2026, 12, 28, 13);
    final (_, next) = await players[0].call('GET', '/v1/league');
    expect(next['tier'], 1);
  });

  test('league: bots are marked, real players replace them', () async {
    await stop();
    await start(config(bots: true));
    final a = Device(base);
    await a.signup('ada@example.org');
    final (_, body) = await a.call('GET', '/v1/league');
    final members = (body['members'] as List).cast<Map<String, dynamic>>();
    expect(members, hasLength(10));
    expect(members.where((m) => m['bot'] == true), hasLength(9));
    expect(members.where((m) => m['you'] == true), hasLength(1));
  });

  test('league: hidden names and reports', () async {
    final rude = Device(base);
    await rude.signup('rude@example.org');
    await rude.sync(practice('running', [0]));
    final others = <Device>[];
    for (var i = 0; i < 3; i++) {
      final d = Device(base);
      await d.signup('o$i@example.org');
      others.add(d);
      final (_, l) = await d.call('GET', '/v1/league');
      final first = (l['members'] as List).first as Map;
      expect(first['name'], 'rude');
      final (status, _) = await d.call('POST', '/v1/league/report', {
        'id': first['id'],
      });
      expect(status, 200);
    }
    final (_, l) = await others.first.call('GET', '/v1/league');
    expect(((l['members'] as List).first as Map)['name'], isNull);
  });

  test('coach: off without a key, then limited per day', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    final question = {
      'messages': [
        {'role': 'user', 'content': 'Help'},
      ],
      'context': 'Level 3',
      'lang': 'de',
    };
    expect((await a.call('POST', '/v1/coach', question)).$1, 503);
    await stop();
    await start(config(key: 'test-key'));
    late Map<String, dynamic> sent;
    openRouter = (r) {
      expect(r.headers['authorization'], 'Bearer test-key');
      sent = jsonDecode(r.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'Ein kleiner Schritt.'},
            },
          ],
        }),
        200,
      );
    };
    final b = Device(base, a.token);
    final (status, body) = await b.call('POST', '/v1/coach', question);
    expect((status, body['reply']), (200, 'Ein kleiner Schritt.'));
    final system = ((sent['messages'] as List).first as Map)['content'];
    expect(system, allOf(contains('Level 3'), contains('German')));
    expect(sent['provider'], {'data_collection': 'deny'});
    openRouter = (_) => http.Response('secret upstream text', 401);
    final (failed, error) = await b.call('POST', '/v1/coach', question);
    expect(failed, 503);
    expect(error, {'error': 'ai_key_invalid'});
    final (limited, _) = await b.call('POST', '/v1/coach', question);
    expect(limited, 429);
    expect((await Device(base).call('POST', '/v1/coach', question)).$1, 401);
  });

  test('area suggestions are validated', () {
    final areas = parseAreas(
      'Here: ${jsonEncode({
        'areas': [
          {'catalogId': 'portuguese'},
          {'catalogId': 'portuguese'},
          {
            'catalogId': '',
            'name': 'Move to Lisbon',
            'icon': 'travel',
            'sensitive': false,
            'practices': [
              for (final e in ['easy', 'easy', 'medium', 'medium', 'hard']) {'text': 'Step $e', 'effort': e},
            ],
            'milestones': ['One', 'Two', 'Three'],
          },
          {'catalogId': '', 'name': 'Broken', 'practices': []},
        ],
      })}',
    );
    expect(areas, hasLength(2));
    expect(areas[0], {'id': 'portuguese'});
    expect((areas[1]['def'] as Map)['name'], 'Move to Lisbon');
    expect(parseAreas('no json'), isEmpty);
  });

  test('large bodies and unknown routes', () async {
    final a = Device(base);
    await a.signup('ada@example.org');
    expect((await a.call('POST', '/v1/sync', 'x' * 1100000)).$1, 413);
    expect((await a.call('GET', '/v1/nothing')).$1, 404);
  });
}
