import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grove_core/grove_core.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:questgrove/api.dart';
import 'package:questgrove/store.dart';
import 'package:questgrove/theme.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late FakePhone phone;
  late DateTime now;
  final stores = <GroveStore>[];
  setUp(() {
    dir = Directory.systemTemp.createTempSync('questgrove');
    phone = FakePhone(dir);
    now = DateTime(2026, 12, 16, 9);
  });
  tearDown(() async {
    await pumpEventQueue();
    for (final s in stores) {
      await s.flushed();
    }
    stores.clear();
    dir.deleteSync(recursive: true);
  });

  Future<GroveStore> start([http.Client? client]) async {
    final s = GroveStore(phone, clock: () => now, httpClient: client);
    await s.load();
    stores.add(s);
    return s;
  }

  void onboard(
    GroveStore s, {
    List<String> areas = const ['running', 'money'],
  }) => s.finishOnboarding(
    name: 'Ada',
    areas: [for (final a in areas) catalog[a]!],
    pace: Pace.steady,
    reminder: 18 * 60,
  );

  test('progress survives a restart and a cut-off last line', () async {
    final a = await start();
    onboard(a);
    for (final q in a.game.dayRecord(a.today).quests.toList()) {
      a.practise(q);
    }
    a.openChest();
    await a.flushed();
    File('${dir.path}/events.jsonl')
        .writeAsStringSync('{"id":"broken', mode: FileMode.append);
    final b = await start();
    expect(b.onboarded, true);
    expect(b.game.xp, a.game.xp);
    expect(b.game.chests, 1);
    b.finishWeekly();
    await b.flushed();
    expect((await start()).game.weeklies, hasLength(1));
  });

  test('undo gives the quest back', () async {
    final s = await start();
    onboard(s);
    final q = s.game.dayRecord(s.today).quests.first;
    s.practise(q);
    expect(s.game.xp, greaterThan(0));
    s.undo(q);
    expect(s.game.xp, 0);
    s.practise(q);
    expect(s.game.isDone(s.today, q), true);
  });

  test('a new day brings new quests; reminders skip a secured day', () async {
    final s = await start();
    onboard(s);
    await pumpEventQueue();
    expect(phone.reminders.first.at, DateTime(2026, 12, 16, 18));
    s.practise(s.game.dayRecord(s.today).quests.first);
    await pumpEventQueue();
    expect(phone.reminders.first.at, DateTime(2026, 12, 17, 18));
    expect(phone.widgetData['progress'], '1/3');
    now = DateTime(2026, 12, 17, 8);
    await s.refresh();
    expect(s.today, '2026-12-17');
    expect(s.game.dayRecord(s.today).quests, hasLength(3));
    expect(s.game.streakOn(s.today).days, 1);
    await s.eraseDevice();
    await pumpEventQueue();
    expect(phone.reminders, isEmpty);
    expect(phone.widgetData['day'], isEmpty);
    expect(phone.widgetData['quest0'], isEmpty);
  });

  test('server addresses', () {
    expect(normalizeServer('grove.example.org/'), 'https://grove.example.org');
    expect(
      normalizeServer(' http://192.168.1.5:8080/x '),
      'http://192.168.1.5:8080',
    );
    expect(normalizeServer('http://truenas.local'), 'http://truenas.local');
    for (final bad in [
      'http://example.org',
      'http://172.40.0.1',
      'ftp://example.org',
      'https://user:pw@example.org',
      'https://',
    ]) {
      expect(() => normalizeServer(bad), throwsA(isA<ApiException>()));
    }
  });

  /// Signs up at a server that answers each sync with [onSync].
  Future<GroveStore> signUp(
    Map<String, dynamic> Function(List<Map<String, dynamic>> events) onSync, {
    List<String> areas = const ['running', 'money'],
  }) async {
    var consent = false;
    final s = await start(
      MockClient((r) async {
        final body = r.body.isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(r.body) as Map<String, dynamic>;
        if (r.url.path.endsWith('consent')) consent = body['sensitive'] as bool;
        return http.Response(
          jsonEncode({
            'app': 'questgrove',
            'token': 't',
            'reply': 'One step.',
            'email': 'ada@example.org',
            'seed': 'seed-of-account',
            'sensitiveOk': consent,
            'profile': {
              'name': 'Ada',
              'pace': 'steady',
              'goals': '',
              'showName': true,
              'at': 0,
            },
            'cursor': 1,
            'more': false,
            'events': <Object>[],
            'rejected': <Object>[],
            if (r.url.path.endsWith('sync'))
              ...onSync((body['events'] as List).cast()),
          }),
          200,
        );
      }),
    );
    onboard(s, areas: areas);
    await s.setServer('http://localhost:1');
    await s.signUp('ada@example.org', 'correct horse', sensitive: false);
    return s;
  }

  test('failed sync keeps events and sends them later', () async {
    var online = false;
    final sent = <Object?>[];
    final s = await signUp((events) {
      if (!online) throw const SocketException('offline');
      sent.addAll(events.map((e) => e['id']));
      return {};
    });
    expect(s.syncError, 'offline');
    s.practise(s.game.dayRecord(s.today).quests.first);
    expect(s.pendingCount, greaterThan(3));
    online = true;
    await s.sync();
    expect(s.pendingCount, 0);
    expect(s.syncError, isNull);
    expect(sent.toSet().length, sent.length);
  });

  test('events that the server refuses stay in line', () async {
    var refuse = true;
    final s = await signUp(
      (events) => {
        if (refuse) 'rejected': [events.first['id']],
      },
    );
    expect((s.pendingCount, s.syncError), (1, 'rejected'));
    refuse = false;
    await s.sync();
    expect((s.pendingCount, s.syncError), (0, null));
  });

  test('sensitive areas leave the device only with consent', () async {
    final sent = <Object?>[];
    final s = await signUp((events) {
      sent.addAll(events);
      return {
        'events': [
          const GroveEvent(
            id: 'from_tablet',
            type: GroveEvent.areaAdd,
            day: '2026-12-16',
            ts: 1,
            data: {'a': 'running'},
          ).toJson(),
        ],
      };
    }, areas: ['smoke_free', 'money']);
    expect(sent, isEmpty);
    expect(s.syncError, 'sensitive_consent');
    expect(s.game.activeIds, contains('running'));
    await s.setSensitiveConsent(true);
    expect(jsonEncode(sent), contains('smoke_free'));
    expect((s.pendingCount, s.syncError), (0, null));

    // The answers of the coach may name the area.
    s.allowCoach(true);
    await s.ask('Help');
    expect(s.chat, hasLength(2));
    await s.setSensitiveConsent(false);
    expect(s.chat, isEmpty);
    expect(s.coachOk, true);
    await s.signOut();
    expect(s.coachOk, false);
  });

  test('the coach does not hear about sensitive areas', () async {
    final s = await start();
    onboard(s, areas: ['smoke_free', 'money']);
    expect(s.coachContext(), contains('Money'));
    expect(s.coachContext(), isNot(contains('Smoke')));
  });

  test('every icon can be drawn', () => expect(iconsComplete, true));
}
