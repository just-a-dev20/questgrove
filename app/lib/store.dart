import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:grove_core/grove_core.dart';
import 'package:http/http.dart' as http;

import 'api.dart';
import 'platform.dart';
import 'text.dart';

const defaultServer = String.fromEnvironment('GROVE_SERVER');

enum AppLook { system, light, dark }

/// Something worth a full-screen moment.
sealed class Celebration {}

class LevelUp extends Celebration {
  LevelUp(this.level);
  final int level;
}

class NewAchievement extends Celebration {
  NewAchievement(this.achievement);
  final Achievement achievement;
}

class NewSkill extends Celebration {
  NewSkill(this.area, this.practice, this.tier);
  final Area area;
  final int practice;
  final int tier;
}

class ChatMessage {
  const ChatMessage(this.mine, this.text);
  final bool mine;
  final String text;
}

/// All state of the app. Progress is a list of events; see [GroveEvent].
class GroveStore extends ChangeNotifier {
  GroveStore(this.phone, {DateTime Function()? clock, this.httpClient})
    : clock = clock ?? DateTime.now;

  final PhonePlatform phone;
  final DateTime Function() clock;
  final http.Client? httpClient;
  static final _random = Random.secure();

  late Directory _dir;
  final Map<String, GroveEvent> _events = {};
  late GameState game;
  late String today;
  Map<String, dynamic> _settings = {};
  String? _token;
  Future<void> _writes = Future.value();

  final List<Celebration> celebrations = [];
  final List<ChatMessage> chat = [];
  bool syncing = false;
  String? syncError;
  bool planning = false;
  Map<String, dynamic>? league;

  // --- Settings ---

  T? _get<T>(String key) {
    final v = _settings[key];
    return v is T ? v : null;
  }

  void _set(String key, Object? value) {
    if (value == null) {
      _settings.remove(key);
    } else {
      _settings[key] = value;
    }
    _saveSettings();
  }

  bool get onboarded => _get<bool>('onboarded') ?? false;
  String get seed => _get<String>('seed')!;
  String get name => _get<String>('name') ?? '';
  String get goals => _get<String>('goals') ?? '';
  Pace get pace => Pace.values.asNameMap()[_get<String>('pace')] ?? Pace.steady;
  bool get showName => _get<bool>('showName') ?? true;
  AppLook get look =>
      AppLook.values.asNameMap()[_get<String>('look')] ?? AppLook.system;
  String? get langSetting => _get<String>('lang');
  int? get reminder => _get<int>('reminder');
  String get server => _get<String>('server') ?? defaultServer;
  String? get email => _get<String>('email');
  bool get sensitiveOk => _get<bool>('sensitiveOk') ?? false;
  bool get coachOk => _get<bool>('coachOk') ?? false;
  DateTime? get lastSync => switch (_get<int>('lastSync')) {
    final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
    null => null,
  };
  bool get signedIn => _token != null && email != null;
  int get pendingCount => _pending.length;
  Set<String> _pending = {};

  Api get api => Api(server, _token, httpClient);

  // --- Start ---

  Future<void> load() async {
    _dir = await phone.directory();
    await _dir.create(recursive: true);
    final settings = File('${_dir.path}/settings.json');
    if (await settings.exists()) {
      try {
        _settings =
            jsonDecode(await settings.readAsString()) as Map<String, dynamic>;
      } on FormatException {
        _settings = {};
      }
    }
    if (_get<String>('seed') == null) _set('seed', _newId());
    _pending = {...?_get<List>('pending')?.cast<String>()};
    final events = File('${_dir.path}/events.jsonl');
    if (await events.exists()) {
      final text = utf8.decode(
        await events.readAsBytes(),
        allowMalformed: true,
      );
      // The next event must not join a line that was cut off by a crash.
      if (text.isNotEmpty && !text.endsWith('\n')) _append('\n');
      for (final line in const LineSplitter().convert(text)) {
        // The cut-off line is skipped.
        try {
          final e = GroveEvent.fromJson(
            jsonDecode(line) as Map<String, dynamic>,
          );
          _events[e.id] = e;
        } on FormatException {
          continue;
        }
      }
    }
    final chatFile = File('${_dir.path}/chat.json');
    if (await chatFile.exists()) {
      try {
        for (final m in jsonDecode(await chatFile.readAsString()) as List) {
          chat.add(ChatMessage((m as List)[0] as bool, m[1] as String));
        }
      } catch (_) {
        chat.clear();
      }
    }
    _token = await phone.readToken();
    today = dayOf(clock());
    _applyLanguage();
    _replay();
  }

  void _applyLanguage() {
    lang =
        langSetting ??
        (PlatformDispatcher.instance.locale.languageCode == 'de' ? 'de' : 'en');
  }

  void _replay() => game = replay(seed, _events.values);

  /// Call when the app comes to the front and once a minute.
  Future<void> refresh({bool force = false}) async {
    final day = dayOf(clock());
    final newDay = day != today;
    today = day;
    if (!onboarded) return;
    if (game.dayRecord(today).planned && !newDay && !force) return;
    if (planning) return;
    planning = true;
    if (newDay) notifyListeners();
    // Another device may have planned this day already.
    if (signedIn) {
      await sync().timeout(const Duration(seconds: 5), onTimeout: () {});
    }
    planning = false;
    _ensurePlan();
    _changed();
  }

  void _ensurePlan() {
    if (game.dayRecord(today).planned || game.activeIds.isEmpty) return;
    final quests = planQuests(game, today, pace);
    _record(GroveEvent.plan, {
      'q': [
        for (final q in quests) {'a': q.area, 'p': q.practice},
      ],
    });
  }

  // --- Events ---

  static String _newId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      20,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  GroveEvent _record(String type, [Map<String, dynamic> data = const {}]) {
    final now = clock();
    // Later events need a later time, also within one millisecond or after
    // the clock was set back. The order within a day depends on it.
    final last = _events.values.fold(0, (m, e) => max(m, e.ts));
    final e = GroveEvent(
      id: _newId(),
      type: type,
      day: today,
      ts: max(now.millisecondsSinceEpoch, last + 1),
      hour: now.hour,
      data: data,
    );
    _events[e.id] = e;
    _append('${jsonEncode(e.toJson())}\n');
    if (signedIn) {
      _pending.add(e.id);
      _saveSettings();
    }
    _replay();
    return e;
  }

  /// Records an event, collects celebrations and starts a sync.
  GroveEvent _act(String type, [Map<String, dynamic> data = const {}]) {
    final before = game;
    final e = _record(type, data);
    final after = game;
    for (final MapEntry(key: id, value: area) in after.areas.entries) {
      final old = before.progress[id];
      for (var i = 0; i < area.practices.length; i++) {
        final tier = after.progress[id]!.tiersOf(i);
        if (tier > (old?.tiersOf(i) ?? 0)) {
          celebrations.add(NewSkill(area, i, tier - 1));
        }
      }
    }
    for (final a in achievements) {
      if (after.achievements.containsKey(a.id) &&
          !before.achievements.containsKey(a.id)) {
        celebrations.add(NewAchievement(a));
      }
    }
    if (after.level.level > before.level.level) {
      celebrations.add(LevelUp(after.level.level));
    }
    _changed();
    unawaited(sync());
    return e;
  }

  Future<void>? _phoneJob;
  bool _phoneAgain = false;

  void _changed() {
    notifyListeners();
    if (_phoneJob != null) {
      _phoneAgain = true;
      return;
    }
    _phoneJob = _updatePhone().whenComplete(() {
      _phoneJob = null;
      if (_phoneAgain) {
        _phoneAgain = false;
        _changed();
      }
    });
  }

  void practise(PracticeRef r) =>
      _act(GroveEvent.practice, {'a': r.area, 'p': r.practice});

  /// Takes back a practice of today. Two devices that were offline may both
  /// have recorded it.
  void undo(PracticeRef r) {
    celebrations.clear();
    for (var id = _eventOf(r); id != null; id = _eventOf(r)) {
      _record(GroveEvent.undo, {'id': id});
    }
    _changed();
    unawaited(sync());
  }

  String? _eventOf(PracticeRef r) {
    final undone = {
      for (final e in _events.values)
        if (e.type == GroveEvent.undo) e.data['id'],
    };
    for (final e in _events.values) {
      if (e.type == GroveEvent.practice &&
          e.day == today &&
          e.data['a'] == r.area &&
          e.data['p'] == r.practice &&
          !undone.contains(e.id)) {
        return e.id;
      }
    }
    return null;
  }

  bool canSwap(int index) {
    final d = game.dayRecord(today);
    return !d.swapped.contains(index) && !d.done.contains(d.quests[index]);
  }

  bool swap(int index) {
    final quests = game.dayRecord(today).quests;
    final other = swapQuest(game, today, quests, quests[index]);
    if (other == null) return false;
    _act(GroveEvent.swap, {'i': index, 'a': other.area, 'p': other.practice});
    return true;
  }

  void reachMilestone(String area, int index) =>
      _act(GroveEvent.milestone, {'a': area, 'i': index});

  void finishWeekly() => _act(GroveEvent.weekly);

  ChestReward openChest() {
    _act(GroveEvent.chest);
    return game.dayRecord(today).chest!;
  }

  void addArea(Area area) {
    _act(GroveEvent.areaAdd, {
      'a': area.id,
      if (area.custom) 'def': area.customToJson(),
    });
    _ensurePlan();
    _changed();
  }

  void removeArea(String id) => _act(GroveEvent.areaRemove, {'a': id});

  static String newAreaId() => 'c_${_newId()}';

  // --- Profile and settings ---

  void finishOnboarding({
    required String name,
    required List<Area> areas,
    required Pace pace,
    required int? reminder,
  }) {
    _settings.addAll({
      'onboarded': true,
      'name': name,
      'pace': pace.name,
      'profileAt': clock().millisecondsSinceEpoch,
    });
    _set('reminder', reminder);
    for (final a in areas) {
      _record(GroveEvent.areaAdd, {
        'a': a.id,
        if (a.custom) 'def': a.customToJson(),
      });
    }
    _ensurePlan();
    celebrations.clear();
    _changed();
  }

  void updateProfile({
    String? name,
    Pace? pace,
    String? goals,
    bool? showName,
  }) {
    _settings.addAll({
      'name': ?name,
      'pace': ?pace?.name,
      'goals': ?goals,
      'showName': ?showName,
      'profileAt': clock().millisecondsSinceEpoch,
    });
    _saveSettings();
    _changed();
    unawaited(sync());
  }

  void setLook(AppLook look) {
    _set('look', look.name);
    notifyListeners();
  }

  void setLanguage(String? value) {
    _set('lang', value);
    _applyLanguage();
    _changed();
  }

  /// Minutes after midnight, or null for no reminder.
  void setReminder(int? minutes) {
    _set('reminder', minutes);
    _changed();
  }

  void allowCoach(bool value) {
    _set('coachOk', value);
    notifyListeners();
  }

  // --- Server ---

  Future<void> setServer(String input) async {
    final address = normalizeServer(input);
    if (address.isNotEmpty) {
      final info = await Api(address, null, httpClient).call('GET', 'info');
      if (info['app'] != 'questgrove') {
        throw const ApiException('not_questgrove');
      }
    }
    if (address != server) await _forgetSession();
    _set('server', address);
    notifyListeners();
  }

  Future<void> signUp(
    String email,
    String password, {
    required bool sensitive,
  }) => _enter('signup', {
    'email': email,
    'password': password,
    'name': name,
    'seed': seed,
    'sensitiveOk': sensitive,
  });

  /// With [replace] the progress on this device is dropped first.
  Future<void> signIn(String email, String password, {bool replace = false}) =>
      _enter('login', {'email': email, 'password': password}, replace: replace);

  Future<void> _enter(
    String path,
    Map<String, dynamic> body, {
    bool replace = false,
  }) async {
    final account = await api.call('POST', 'auth/$path', body);
    if (replace) {
      _events.clear();
      _settings.remove('profileAt');
      _write(() => File('${_dir.path}/events.jsonl').writeAsString(''));
    }
    if (email != account['email']) _forgetCoach();
    _token = account['token'] as String;
    await phone.writeToken(_token);
    _set('email', account['email']);
    _set('cursor', 0);
    _pending = {
      for (final e in _events.values)
        if (e.type != GroveEvent.league) e.id,
    };
    _readAccount(account);
    if (!onboarded && path == 'login') {
      _set('onboarded', true);
    }
    _replay();
    await sync();
    await refresh(force: true);
    celebrations.clear();
    notifyListeners();
  }

  void _readAccount(Map<String, dynamic> account) {
    _settings['seed'] = account['seed'];
    _takeConsent(account['sensitiveOk'] == true);
    final p = account['profile'] as Map<String, dynamic>;
    if ((p['at'] as int) > (_get<int>('profileAt') ?? 0) || name.isEmpty) {
      _settings.addAll({
        'name': p['name'],
        'pace': p['pace'],
        'goals': p['goals'],
        'showName': p['showName'],
        'profileAt': p['at'],
      });
    }
    _saveSettings();
  }

  int _consentChanges = 0;
  Future<void>? _running;
  bool _again = false;

  /// Sends new events and fetches those of other devices.
  Future<void> sync() {
    if (!signedIn) return Future.value();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _sync().whenComplete(() {
      _running = null;
      if (_again) {
        _again = false;
        unawaited(sync());
      }
    });
  }

  Future<void> _sync() async {
    syncing = true;
    notifyListeners();
    final token = _token;
    final refused = <String>{};
    // Without consent nothing sensitive leaves the device. The events build on
    // each other, so all of them wait. Those of other devices still arrive.
    bool paused() =>
        !sensitiveOk &&
        _pending.any(
          (id) => switch (_events[id]) {
            final e? => isSensitiveEvent(e, game.areas),
            null => false,
          },
        );
    Iterable<String> ready() =>
        paused() ? const [] : _pending.where((id) => !refused.contains(id));
    try {
      var more = true;
      while (more && token == _token) {
        final batch = ready().take(500).toList();
        final changes = _consentChanges;
        final res = await api.call('POST', 'sync', {
          'cursor': _get<int>('cursor') ?? 0,
          'events': [for (final id in batch) ?_events[id]?.toJson()],
          if (name.isNotEmpty)
            'profile': {
              'name': name,
              'pace': pace.name,
              'goals': goals,
              'showName': showName,
              'at': _get<int>('profileAt') ?? 0,
            },
        });
        // Signed out while the request was running.
        if (token != _token) return;
        // Refused events stay here and are offered again next time.
        refused.addAll((res['rejected'] as List).whereType<String>());
        _pending.removeAll(batch.where((id) => !refused.contains(id)));
        final fresh = <GroveEvent>[];
        for (final raw in res['events'] as List) {
          final e = GroveEvent.fromJson(raw as Map<String, dynamic>);
          if (!_events.containsKey(e.id)) fresh.add(e);
        }
        if (fresh.isNotEmpty) {
          _events.addEntries(fresh.map((e) => MapEntry(e.id, e)));
          _append(fresh.map((e) => '${jsonEncode(e.toJson())}\n').join());
        }
        _settings['cursor'] = res['cursor'];
        _settings['lastSync'] = clock().millisecondsSinceEpoch;
        final oldSeed = seed;
        // This answer may be older than a change of the consent.
        if (changes != _consentChanges) res['sensitiveOk'] = sensitiveOk;
        _readAccount(res);
        if (fresh.isNotEmpty || seed != oldSeed) _replay();
        more = res['more'] == true || ready().isNotEmpty;
      }
      syncError = paused()
          ? 'sensitive_consent'
          : refused.isEmpty
          ? null
          : 'rejected';
    } on ApiException catch (e) {
      // The answer may belong to a session that is over.
      if (token != _token) return;
      syncError = e.code;
      if (e.code == 'signed_out') await _forgetSession(keepEmail: true);
      if (e.code == 'sensitive_consent' && sensitiveOk) {
        // Withdrawn on another device. The next run only fetches.
        _takeConsent(false);
        _again = true;
      }
    } finally {
      syncing = false;
      _changed();
    }
  }

  Future<void> _forgetSession({bool keepEmail = false}) async {
    _token = null;
    league = null;
    _pending = {};
    if (!keepEmail) {
      _forgetCoach();
      _set('email', null);
      _set('sensitiveOk', null);
    }
    await phone.writeToken(null);
  }

  /// The consent and the chat belong to one account on one server.
  void _forgetCoach() {
    _set('coachOk', null);
    clearChat();
  }

  void _takeConsent(bool ok) {
    if (ok == sensitiveOk) return;
    _consentChanges++;
    // Old answers can name a sensitive area and would be sent again.
    if (!ok) clearChat();
    _set('sensitiveOk', ok);
  }

  Future<void> signOut() async {
    final old = api;
    syncError = null;
    await _forgetSession();
    notifyListeners();
    try {
      await old.call('POST', 'auth/logout');
    } on ApiException {
      // The session then ends on its own.
    }
  }

  Future<void> deleteAccount(String password) async {
    await api.call('DELETE', 'me', {'password': password});
    await _forgetSession();
    notifyListeners();
  }

  Future<void> setSensitiveConsent(bool ok) async {
    await api.call('PUT', 'me/consent', {'sensitive': ok});
    _takeConsent(ok);
    if (ok) {
      // After an earlier withdrawal the server has none of the events.
      _pending = {
        for (final e in _events.values)
          if (e.type != GroveEvent.league) e.id,
      };
      await sync();
    } else {
      syncError = null;
      notifyListeners();
    }
  }

  Future<void> loadLeague() async {
    await sync();
    league = await api.call('GET', 'league');
    notifyListeners();
  }

  // --- Coach ---

  Future<void> ask(String question) async {
    final mine = ChatMessage(true, question), sensitive = sensitiveOk;
    final token = _token, changes = _consentChanges;
    chat.add(mine);
    notifyListeners();
    try {
      final recent = chat.length > 20 ? chat.sublist(chat.length - 20) : chat;
      final res = await api.call('POST', 'coach', {
        'messages': [
          for (final m in recent)
            {'role': m.mine ? 'user' : 'assistant', 'content': m.text},
        ],
        'context': coachContext(),
        'sensitive': sensitive,
        'lang': lang,
      }, const Duration(seconds: 70));
      // The chat may have been deleted while the coach was thinking.
      if (chat.contains(mine)) {
        chat.add(ChatMessage(false, res['reply'] as String));
      }
    } on ApiException catch (e) {
      final open = chat.remove(mine);
      if (e.code != 'sensitive_consent' || !sensitive) rethrow;
      if (token != _token || changes != _consentChanges) return;
      // The withdrawal still applies when the user has cleared the chat.
      _takeConsent(false);
      if (open) await ask(question);
    } finally {
      _saveChat();
      notifyListeners();
    }
  }

  void clearChat() {
    chat.clear();
    _saveChat();
    notifyListeners();
  }

  void _saveChat() {
    if (chat.length > 100) chat.removeRange(0, chat.length - 100);
    final text = jsonEncode([
      for (final m in chat) [m.mine, m.text],
    ]);
    _replaceFile('chat.json', text);
  }

  /// The status that goes to the AI. Sensitive areas only with consent.
  String coachContext() {
    bool hidden(String id) => game.areas[id]!.sensitive && !sensitiveOk;
    final streak = game.streakOn(today);
    final day = game.dayRecord(today);
    String quest(PracticeRef q) =>
        '${game.areas[q.area]!.practices[q.practice].text.t} '
        '(${game.areas[q.area]!.name.t}, '
        '${day.done.contains(q) ? 'done' : 'open'})';
    final week = weekOfDay(today);
    final lines = [
      'Name: $name',
      if (goals.isNotEmpty) 'Goals: $goals',
      'Level ${game.level.level}, rank ${rankFor(game.level.level).t}',
      'Streak: ${streak.days} days, ${streak.secured ? 'secured today' : 'not secured today'}',
      'Pace: ${pace.name}. Hour of day: ${clock().hour}',
      for (final a in game.activeAreas)
        if (!hidden(a.id))
          'Area ${a.name.t}: level ${game.progress[a.id]!.level}, '
              '${game.progress[a.id]!.skills}/${skillCount(a)} skills',
      for (final q in day.quests)
        if (!hidden(q.area)) 'Quest today: ${quest(q)}',
      'Weekly challenge: ${Rules.weeklyChallenge(week).t} '
          '(${game.weeklies.contains(week) ? 'done' : 'open'})',
    ];
    final text = lines.join('\n');
    return text.length > 3900 ? text.substring(0, 3900) : text;
  }

  Future<List<Area>> suggestAreas(String text) async {
    final res = await api.call('POST', 'coach/areas', {
      'goals': text,
      'lang': lang,
    }, const Duration(seconds: 70));
    return [
      for (final a in (res['areas'] as List).cast<Map<String, dynamic>>())
        catalog[a['id']] ?? Area.customFromJson(a['id'] as String, a['def']),
    ];
  }

  // --- Device data ---

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
    'app': 'questgrove',
    'seed': seed,
    'name': name,
    'pace': pace.name,
    'goals': goals,
    'events': [for (final e in _events.values) e.toJson()],
  });

  /// Removes everything from this device. The account stays on the server.
  Future<void> eraseDevice() async {
    await _forgetSession();
    await _writes;
    for (final f in ['events.jsonl', 'settings.json', 'chat.json']) {
      final file = File('${_dir.path}/$f');
      if (await file.exists()) await file.delete();
    }
    final keep = server;
    _events.clear();
    _settings = {'seed': _newId()};
    if (keep.isNotEmpty) _settings['server'] = keep;
    _saveSettings();
    chat.clear();
    celebrations.clear();
    syncError = null;
    _applyLanguage();
    _replay();
    _changed();
  }

  void _append(String lines) => _write(
    () =>
        File('${_dir.path}/events.jsonl')
            .writeAsString(lines, mode: FileMode.append, flush: true),
  );

  void _write(Future<void> Function() job) {
    _writes = _writes.then((_) => job()).catchError((Object e) {
      debugPrint('Saving failed: $e');
    });
  }

  /// Waits until everything is on disk.
  Future<void> flushed() => _writes;

  void _saveSettings() {
    _settings['pending'] = _pending.toList();
    _replaceFile('settings.json', jsonEncode(_settings));
  }

  /// Writes a new file first, so a crash never leaves half a file.
  void _replaceFile(String name, String text) => _write(() async {
    final part = File('${_dir.path}/$name.part');
    await part.writeAsString(text, flush: true);
    await part.rename('${_dir.path}/$name');
  });

  // --- Home screen widget and reminders ---

  Future<void> _updatePhone() async {
    final day = game.dayRecord(today);
    final streak = game.streakOn(today);
    try {
      await phone.updateWidget({
        // Without a day the widget shows its empty state.
        'day': onboarded ? today : '',
        'streak': '${streak.days}',
        'streakLabel': tr(
          'day streak',
          streak.days == 1 ? 'Tag Serie' : 'Tage Serie',
        ),
        'level': 'Level ${game.level.level}',
        'progress':
            '${day.quests.where(day.done.contains).length}/${day.quests.length}',
        'league': switch (league?['tier']) {
          final int tier => leagueTiers[tier].t,
          _ => '',
        },
        'stale': tr(
          'New quests are ready. Open the app.',
          'Neue Quests warten. Öffne die App.',
        ),
        for (var i = 0; i < Rules.questsPerDay; i++) ...{
          'quest$i': i < day.quests.length
              ? game
                    .areas[day.quests[i].area]!
                    .practices[day.quests[i].practice]
                    .text
                    .t
              : '',
          'done$i': i < day.quests.length && day.done.contains(day.quests[i])
              ? '1'
              : '',
        },
      });
      await phone.schedule(_reminders(streak.secured));
    } catch (e) {
      debugPrint('Widget or reminder: $e');
    }
  }

  /// Reminders for two weeks. Whoever stays away longer is left in peace.
  List<({DateTime at, String title, String body})> _reminders(bool secured) {
    final minutes = reminder;
    if (minutes == null || !onboarded) return const [];
    final now = clock();
    return [
      for (var i = 0; i < 14; i++)
        if (DateTime(
              now.year,
              now.month,
              now.day + i,
              minutes ~/ 60,
              minutes % 60,
            )
            case final at when at.isAfter(now) && !(i == 0 && secured))
          (
            at: at,
            title: tr('Your grove is waiting', 'Dein Hain wartet'),
            body: tr(
              'One small quest keeps your streak alive.',
              'Eine kleine Quest hält deine Serie am Leben.',
            ),
          ),
    ];
  }
}
