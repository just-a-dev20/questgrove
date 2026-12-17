import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:grove_core/grove_core.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:sqlite3/sqlite3.dart';

import 'ai_service.dart';
import 'api_error.dart';
import 'config.dart';
import 'league_service.dart';
import 'mail_service.dart';
import 'security.dart';
import 'store.dart';

const serverVersion = '1.0.0';

const _maxBody = 1024 * 1024;
const _maxEventSize = 4096;
const _maxEventsPerUser = 50000;
const _pageSize = 1000;
const _sessionLife = Duration(days: 90);
const _codeLife = Duration(minutes: 15);
const _maxCodeAttempts = 5;

class GroveServer {
  GroveServer(
    this.config, {
    DateTime Function()? now,
    http.Client? client,
    SendMail? sendMail,
    Random? random,
  }) : now = now ?? DateTime.now,
       db = openStore(config.databasePath),
       ai = AiService(config, client ?? http.Client()),
       sendMail = sendMail ?? smtpSender(config) {
    league = LeagueService(
      db,
      this.now,
      bots: config.leagueBots,
      random: random,
    );
    _perAddress = RateLimiter(20, const Duration(minutes: 5), this.now);
    _perAccount = RateLimiter(10, const Duration(minutes: 15), this.now);
    _perMailbox = RateLimiter(5, const Duration(minutes: 15), this.now);
  }

  final Config config;
  final DateTime Function() now;
  final Database db;
  final AiService ai;
  final SendMail? sendMail;
  late final LeagueService league;
  late final RateLimiter _perAddress;
  late final RateLimiter _perAccount;
  late final RateLimiter _perMailbox;

  int get _ms => now().millisecondsSinceEpoch;

  void close() => db.close();

  /// Regular work. Call it every hour.
  void housekeeping() {
    league.closeFinishedWeeks();
    final oldest = leagueWeekAt(now().subtract(const Duration(days: 56)));
    final today = dayOf(now().toUtc());
    db
      ..execute('DELETE FROM sessions WHERE expires_at < ?', [_ms])
      ..execute('DELETE FROM reset_codes WHERE expires_at < ?', [_ms])
      ..execute('DELETE FROM league_groups WHERE closed = 1 AND week < ?', [
        oldest,
      ])
      ..execute('DELETE FROM ai_usage WHERE day < ?', [today])
      ..execute('DELETE FROM ai_total WHERE day < ?', [today]);
  }

  Handler get handler {
    final r = Router(notFoundHandler: (_) => _json({'error': 'not_found'}, 404))
      ..get('/healthz', (Request _) {
        db.select('SELECT 1');
        return Response.ok('ok');
      })
      ..get('/v1/info', _info)
      ..post('/v1/auth/signup', _signup)
      ..post('/v1/auth/login', _login)
      ..post('/v1/auth/logout', _logout)
      ..post('/v1/auth/password', _user(_changePassword))
      ..post('/v1/auth/reset-request', _resetRequest)
      ..post('/v1/auth/reset', _reset)
      ..delete('/v1/me', _user(_deleteAccount))
      ..get('/v1/me/export', _user(_export))
      ..put('/v1/me/consent', _user(_consent))
      ..post('/v1/sync', _user(_sync))
      ..get('/v1/league', _user(_league))
      ..post('/v1/league/report', _user(_report))
      ..post('/v1/coach', _user(_coach))
      ..post('/v1/coach/areas', _user(_suggest));
    return const Pipeline()
        .addMiddleware(_log)
        .addMiddleware(_errors)
        .addHandler(r.call);
  }

  // --- Middleware and helpers ---

  Handler _log(Handler inner) => (request) async {
    final watch = Stopwatch()..start();
    final response = await inner(request);
    if (request.url.path != 'healthz') {
      stdout.writeln(
        '${request.method} /${request.url.path} ${response.statusCode} ${watch.elapsedMilliseconds}ms',
      );
    }
    return response;
  };

  Handler _errors(Handler inner) => (request) async {
    try {
      return await inner(request);
    } on ApiError catch (e) {
      return _json({'error': e.code}, e.status);
    } on HijackException {
      rethrow;
    } catch (e, s) {
      stderr.writeln('${e.runtimeType} on /${request.url.path}\n$s');
      return _json({'error': 'internal'}, 500);
    }
  };

  static Response _json(Object body, [int status = 200]) => Response(
    status,
    body: jsonEncode(body),
    headers: const {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'no-store',
      'x-content-type-options': 'nosniff',
    },
  );

  static Future<Map<String, dynamic>> _body(Request request) async {
    final bytes = <int>[];
    await for (final chunk in request.read()) {
      bytes.addAll(chunk);
      if (bytes.length > _maxBody) throw const ApiError(413, 'too_large');
    }
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiError(400, 'bad_request');
    }
  }

  static String _text(
    Map<String, dynamic> m,
    String key, {
    int min = 1,
    required int max,
  }) {
    final v = m[key];
    if (v is! String || v.trim().length < min || v.trim().length > max) {
      throw ApiError(400, 'invalid_$key');
    }
    return v.trim();
  }

  static String _password(Map<String, dynamic> m, [String key = 'password']) {
    final v = m[key];
    if (v is! String || v.length < 8 || v.length > 128) {
      throw const ApiError(400, 'invalid_password');
    }
    return v;
  }

  static String _email(Map<String, dynamic> m) {
    final v = _text(m, 'email', max: 254).toLowerCase();
    if (!RegExp(r'^[^@\s,;<>"]+@[^@\s,;<>"]+\.[^@\s,;<>"]+$').hasMatch(v)) {
      throw const ApiError(400, 'invalid_email');
    }
    return v;
  }

  static String _lang(Map<String, dynamic> m) =>
      m['lang'] == 'de' ? 'de' : 'en';

  void _limitAddress(Request request) {
    var address =
        (request.context['shelf.io.connection_info'] as HttpConnectionInfo?)
            ?.remoteAddress
            .address ??
        'unknown';
    if (config.trustProxy) {
      // The last entry is the one our own proxy added.
      final forwarded = request.headers['x-forwarded-for']?.split(',').last;
      if (forwarded != null && forwarded.trim().isNotEmpty) {
        address = forwarded.trim();
      }
    }
    if (!_perAddress.allow(address)) throw const ApiError(429, 'too_many');
  }

  String _newSession(String userId) {
    final token = randomToken();
    db.execute('INSERT INTO sessions VALUES (?, ?, ?)', [
      sha256Hex(token),
      userId,
      now().add(_sessionLife).millisecondsSinceEpoch,
    ]);
    return token;
  }

  static String? _token(Request request) {
    final header = request.headers['authorization'];
    return header != null && header.startsWith('Bearer ')
        ? header.substring(7)
        : null;
  }

  /// Runs [inner] for the signed-in user.
  Future<Response> Function(Request) _user(
    FutureOr<Response> Function(Request request, String userId) inner,
  ) => (request) async {
    final token = _token(request);
    if (token == null) throw const ApiError(401, 'signed_out');
    final hash = sha256Hex(token);
    final rows = db.select(
      'SELECT user_id, expires_at FROM sessions WHERE token_hash = ? AND expires_at > ?',
      [hash, _ms],
    );
    if (rows.isEmpty) throw const ApiError(401, 'signed_out');
    final extended = now().add(_sessionLife).millisecondsSinceEpoch;
    if (extended - (rows.first['expires_at'] as int) >
        const Duration(days: 1).inMilliseconds) {
      db.execute('UPDATE sessions SET expires_at = ? WHERE token_hash = ?', [
        extended,
        hash,
      ]);
    }
    return inner(request, rows.first['user_id'] as String);
  };

  Row _row(String userId) =>
      db.select('SELECT * FROM users WHERE id = ?', [userId]).first;

  Map<String, dynamic> _account(String userId) {
    final u = _row(userId);
    return {
      'email': u['email'],
      'seed': u['seed'],
      'sensitiveOk': u['sensitive_ok'] == 1,
      'profile': {
        'name': u['name'],
        'pace': u['pace'],
        'goals': u['goals'],
        'showName': u['show_name'] == 1,
        'at': u['profile_at'],
      },
    };
  }

  List<GroveEvent> _events(String userId) => [
    for (final r in db.select('SELECT body FROM events WHERE user_id = ?', [
      userId,
    ]))
      GroveEvent.fromJson(jsonDecode(r['body'] as String)),
  ];

  GameState _state(String userId) =>
      replay(_row(userId)['seed'] as String, _events(userId));

  // --- Account ---

  Response _info(Request _) => _json({
    'app': 'questgrove',
    'version': serverVersion,
    'coach': ai.enabled,
    'mail': sendMail != null,
    'signup': config.allowSignup,
  });

  Future<Response> _signup(Request request) async {
    if (!config.allowSignup) throw const ApiError(403, 'signup_closed');
    _limitAddress(request);
    final m = await _body(request);
    final email = _email(m), password = _password(m);
    final name = _text(m, 'name', max: 30);
    final seed = _text(m, 'seed', min: 8, max: 64);
    final id = randomToken(16);
    final hash = await hashPassword(password);
    try {
      db.execute(
        '''INSERT INTO users (id, email, password, created_at, seed, name,
             profile_at, sensitive_ok) VALUES (?, ?, ?, ?, ?, ?, 0, ?)''',
        [id, email, hash, _ms, seed, name, m['sensitiveOk'] == true ? 1 : 0],
      );
    } on SqliteException catch (e) {
      // 2067: UNIQUE constraint failed.
      if (e.extendedResultCode == 2067) {
        throw const ApiError(409, 'email_taken');
      }
      rethrow;
    }
    return _json({'token': _newSession(id), ..._account(id)}, 201);
  }

  Future<Response> _login(Request request) async {
    _limitAddress(request);
    final m = await _body(request);
    final email = _email(m);
    if (!_perAccount.allow(email)) throw const ApiError(429, 'too_many');
    final password = _password(m);
    final rows = db.select('SELECT id, password FROM users WHERE email = ?', [
      email,
    ]);
    if (rows.isEmpty) {
      // Same work as for a real account, so the time reveals nothing.
      await hashPassword(password);
      throw const ApiError(401, 'wrong_login');
    }
    final id = rows.first['id'] as String;
    if (!await _verify(id, password, rows.first['password'] as String)) {
      throw const ApiError(401, 'wrong_login');
    }
    return _json({'token': _newSession(id), ..._account(id)});
  }

  Response _logout(Request request) {
    final token = _token(request);
    if (token != null) {
      db.execute('DELETE FROM sessions WHERE token_hash = ?', [
        sha256Hex(token),
      ]);
    }
    return _json({'ok': true});
  }

  /// Checking takes a moment. A password that was replaced in the meantime is
  /// not valid any more.
  Future<bool> _verify(String userId, String password, String stored) async =>
      await verifyPassword(password, stored) &&
      db.select('SELECT 1 FROM users WHERE id = ? AND password = ?', [
        userId,
        stored,
      ]).isNotEmpty;

  /// Returns the stored hash.
  Future<String> _checkPassword(String userId, String password) async {
    final u = _row(userId);
    if (!_perAccount.allow(u['email'] as String)) {
      throw const ApiError(429, 'too_many');
    }
    final stored = u['password'] as String;
    if (!await _verify(userId, password, stored)) {
      throw const ApiError(403, 'wrong_password');
    }
    return stored;
  }

  Future<Response> _changePassword(Request request, String userId) async {
    final m = await _body(request);
    final old = await _checkPassword(userId, _password(m, 'current'));
    final hash = await hashPassword(_password(m));
    db.execute('UPDATE users SET password = ? WHERE id = ? AND password = ?', [
      hash,
      userId,
      old,
    ]);
    if (db.updatedRows == 0) throw const ApiError(403, 'wrong_password');
    db.execute('DELETE FROM sessions WHERE user_id = ? AND token_hash <> ?', [
      userId,
      sha256Hex(_token(request)!),
    ]);
    return _json({'ok': true});
  }

  Future<Response> _resetRequest(Request request) async {
    final send = sendMail;
    if (send == null) throw const ApiError(501, 'mail_disabled');
    _limitAddress(request);
    final m = await _body(request);
    final email = _email(m);
    if (!_perMailbox.allow(email)) throw const ApiError(429, 'too_many');
    final rows = db.select('SELECT id FROM users WHERE email = ?', [email]);
    if (rows.isNotEmpty) {
      final code = randomCode();
      db.execute('INSERT OR REPLACE INTO reset_codes VALUES (?, ?, ?, 0)', [
        rows.first['id'],
        sha256Hex(code),
        now().add(_codeLife).millisecondsSinceEpoch,
      ]);
      final german = _lang(m) == 'de';
      unawaited(
        send(
          email,
          german ? 'Dein Code: $code' : 'Your code: $code',
          german
              ? 'Mit dem Code $code setzt du dein Questgrove-Passwort zurück. Er gilt 15 Minuten.\n\nWenn du das nicht warst, ignoriere diese E-Mail.'
              : 'Use the code $code to reset your Questgrove password. It is valid for 15 minutes.\n\nIf this was not you, ignore this email.',
        ).catchError(
          (Object e) => stderr.writeln('Mail failed: ${e.runtimeType}'),
        ),
      );
    }
    // The same answer for unknown addresses.
    return _json({'ok': true});
  }

  Future<Response> _reset(Request request) async {
    _limitAddress(request);
    final m = await _body(request);
    final email = _email(m), password = _password(m);
    final code = _text(m, 'code', min: 6, max: 6);
    final rows = db.select(
      '''SELECT c.user_id, c.code_hash FROM reset_codes c
         JOIN users u ON u.id = c.user_id
         WHERE u.email = ? AND c.expires_at > ? AND c.attempts < ?''',
      [email, _ms, _maxCodeAttempts],
    );
    if (rows.isEmpty) throw const ApiError(400, 'wrong_code');
    final id = rows.first['user_id'] as String;
    if (!sameText(rows.first['code_hash'] as String, sha256Hex(code))) {
      db.execute(
        'UPDATE reset_codes SET attempts = attempts + 1 WHERE user_id = ?',
        [id],
      );
      throw const ApiError(400, 'wrong_code');
    }
    db.execute('DELETE FROM reset_codes WHERE user_id = ?', [id]);
    final hash = await hashPassword(password);
    db
      ..execute('UPDATE users SET password = ? WHERE id = ?', [hash, id])
      ..execute('DELETE FROM sessions WHERE user_id = ?', [id]);
    return _json({'ok': true});
  }

  Future<Response> _deleteAccount(Request request, String userId) async {
    await _checkPassword(userId, _password(await _body(request)));
    db.execute('DELETE FROM users WHERE id = ?', [userId]);
    return _json({'ok': true});
  }

  Response _export(Request _, String userId) {
    final u = _row(userId);
    return _json({
      ..._account(userId),
      'createdAt': u['created_at'],
      'leagueTier': u['league_tier'],
      'events': [
        for (final r in db.select(
          'SELECT body FROM events WHERE user_id = ? ORDER BY seq',
          [userId],
        ))
          jsonDecode(r['body'] as String),
      ],
    });
  }

  Future<Response> _consent(Request request, String userId) async {
    final ok = (await _body(request))['sensitive'] == true;
    db.transaction(() {
      db.execute('UPDATE users SET sensitive_ok = ? WHERE id = ?', [
        ok ? 1 : 0,
        userId,
      ]);
      // Without consent nothing from such areas may stay here. The events
      // depend on each other, so the whole history goes; devices keep it.
      if (!ok && _events(userId).any(isSensitiveEvent)) {
        db
          ..execute('DELETE FROM events WHERE user_id = ?', [userId])
          ..execute('UPDATE league_members SET points = 0 WHERE user_id = ?', [
            userId,
          ]);
      }
    });
    return _json({'ok': true});
  }

  // --- Sync ---

  Future<Response> _sync(Request request, String userId) async {
    final m = await _body(request);
    final cursor = m['cursor'], incoming = m['events'];
    if (cursor is! int || incoming is! List) {
      throw const ApiError(400, 'bad_request');
    }
    final latestDay = addDays(dayOf(now().toUtc()), 1);
    final accepted = <GroveEvent>[];
    final rejected = <Object?>[];
    for (final raw in incoming) {
      try {
        final e = GroveEvent.fromJson(raw as Map<String, dynamic>);
        if (!GroveEvent.clientTypes.contains(e.type) ||
            e.day.compareTo(latestDay) > 0 ||
            jsonEncode(raw).length > _maxEventSize) {
          throw const FormatException();
        }
        accepted.add(e);
      } catch (_) {
        rejected.add(raw is Map ? raw['id'] : null);
      }
    }
    if (_row(userId)['sensitive_ok'] == 0 && accepted.any(isSensitiveEvent)) {
      throw const ApiError(409, 'sensitive_consent');
    }
    var added = 0;
    db.transaction(() {
      final stored =
          db.select('SELECT COUNT(*) n FROM events WHERE user_id = ?', [
                userId,
              ]).first['n']
              as int;
      if (stored + accepted.length > _maxEventsPerUser) {
        throw const ApiError(413, 'too_many_events');
      }
      for (final e in accepted) {
        db.execute(
          'INSERT OR IGNORE INTO events (user_id, id, body) VALUES (?, ?, ?)',
          [userId, e.id, jsonEncode(e.toJson())],
        );
        added += db.updatedRows;
      }
      _saveProfile(userId, m['profile']);
    });
    if (added > 0) {
      final state = _state(userId);
      if (state.weekPoints(league.week) > 0 || league.isMember(userId)) {
        league.update(userId, () => state);
      }
    }
    final rows = db.select(
      'SELECT seq, body FROM events WHERE user_id = ? AND seq > ? ORDER BY seq LIMIT ?',
      [userId, cursor, _pageSize],
    );
    return _json({
      'cursor': rows.isEmpty ? cursor : rows.last['seq'],
      'more': rows.length == _pageSize,
      'events': [for (final r in rows) jsonDecode(r['body'] as String)],
      'rejected': rejected,
      ..._account(userId),
    });
  }

  /// The newest profile wins.
  void _saveProfile(String userId, Object? raw) {
    if (raw is! Map<String, dynamic>) return;
    final at = raw['at'];
    if (at is! int) throw const ApiError(400, 'invalid_profile');
    final pace = raw['pace'];
    if (!Pace.values.any((p) => p.name == pace)) {
      throw const ApiError(400, 'invalid_profile');
    }
    db.execute(
      '''UPDATE users SET name = ?, pace = ?, goals = ?, show_name = ?,
           profile_at = ?5 WHERE id = ?6 AND profile_at < ?5''',
      [
        _text(raw, 'name', max: 30),
        pace,
        _text(raw, 'goals', min: 0, max: 500),
        raw['showName'] == false ? 0 : 1,
        min(at, _ms),
        userId,
      ],
    );
  }

  // --- League ---

  Response _league(Request _, String userId) {
    league.update(userId, () => _state(userId));
    return _json(league.view(userId));
  }

  Future<Response> _report(Request request, String userId) async {
    final id = (await _body(request))['id'];
    if (id is! int) throw const ApiError(400, 'bad_request');
    league.report(userId, id);
    return _json({'ok': true});
  }

  // --- AI ---

  /// Counts one request against both daily limits and runs [call].
  Future<T> _metered<T>(String userId, Future<T> Function() call) async {
    if (!ai.enabled) throw const ApiError(503, 'ai_disabled');
    final day = dayOf(now().toUtc());
    int used(String sql, List<Object?> args) {
      final rows = db.select(sql, args);
      return rows.isEmpty ? 0 : rows.first['used'] as int;
    }

    if (used('SELECT used FROM ai_usage WHERE user_id = ? AND day = ?', [
          userId,
          day,
        ]) >=
        config.aiPerUserPerDay) {
      throw const ApiError(429, 'ai_limit_user');
    }
    if (used('SELECT used FROM ai_total WHERE day = ?', [day]) >=
        config.aiTotalPerDay) {
      throw const ApiError(429, 'ai_limit_total');
    }
    db
      ..execute(
        '''INSERT INTO ai_usage VALUES (?, ?, 1)
           ON CONFLICT DO UPDATE SET used = used + 1''',
        [userId, day],
      )
      ..execute(
        '''INSERT INTO ai_total VALUES (?, 1)
           ON CONFLICT DO UPDATE SET used = used + 1''',
        [day],
      );
    return call();
  }

  Future<Response> _coach(Request request, String userId) async {
    final m = await _body(request);
    // The app may not know yet that another device withdrew the consent.
    if (m['sensitive'] == true && _row(userId)['sensitive_ok'] == 0) {
      throw const ApiError(409, 'sensitive_consent');
    }
    final raw = m['messages'];
    if (raw is! List || raw.isEmpty || raw.length > 20) {
      throw const ApiError(400, 'bad_request');
    }
    final messages = <Map<String, String>>[];
    for (final x in raw) {
      if (x is! Map<String, dynamic>) throw const ApiError(400, 'bad_request');
      final role = x['role'];
      if (role != 'user' && role != 'assistant') {
        throw const ApiError(400, 'bad_request');
      }
      messages.add({
        'role': role as String,
        'content': _text(x, 'content', max: 2000),
      });
    }
    if (messages.last['role'] != 'user') {
      throw const ApiError(400, 'bad_request');
    }
    final context = _text(m, 'context', min: 0, max: 4000);
    final reply = await _metered(
      userId,
      () => ai.coach(messages: messages, context: context, lang: _lang(m)),
    );
    return _json({'reply': reply});
  }

  Future<Response> _suggest(Request request, String userId) async {
    final m = await _body(request);
    final goals = _text(m, 'goals', min: 3, max: 500);
    final areas = await _metered(
      userId,
      () => ai.suggestAreas(goals: goals, lang: _lang(m)),
    );
    return _json({'areas': areas});
  }
}
