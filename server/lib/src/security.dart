import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

final _random = Random.secure();

String randomToken([int bytes = 32]) => base64Url
    .encode([for (var i = 0; i < bytes; i++) _random.nextInt(256)])
    .replaceAll('=', '');

String randomCode() => _random.nextInt(1000000).toString().padLeft(6, '0');

String sha256Hex(String text) => const DartSha256()
    .hashSync(utf8.encode(text))
    .bytes
    .map((b) => b.toRadixString(16).padLeft(2, '0'))
    .join();

bool sameText(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}

/// Argon2id with the OWASP minimum: 19 MiB, two passes, one lane.
const _memory = 19456, _passes = 2;

Future<String> _derive(String password, String salt, int memory, int passes) =>
    Isolate.run(() async {
      final key = await Argon2id(
        parallelism: 1,
        memory: memory,
        iterations: passes,
        hashLength: 32,
      ).deriveKeyFromPassword(password: password, nonce: base64.decode(salt));
      return base64.encode(await key.extractBytes());
    });

Future<String> hashPassword(String password) async {
  final salt = base64.encode([
    for (var i = 0; i < 16; i++) _random.nextInt(256),
  ]);
  final key = await _derive(password, salt, _memory, _passes);
  return 'argon2id,$_memory,$_passes,$salt,$key';
}

Future<bool> verifyPassword(String password, String stored) async {
  final [_, memory, passes, salt, key] = stored.split(',');
  final actual = await _derive(
    password,
    salt,
    int.parse(memory),
    int.parse(passes),
  );
  return sameText(actual, key);
}

/// Sliding-window limit, kept in memory.
class RateLimiter {
  RateLimiter(this.max, this.window, this.now);
  final int max;
  final Duration window;
  final DateTime Function() now;
  final Map<String, List<DateTime>> _hits = {};

  bool allow(String key) {
    final t = now(), from = t.subtract(window);
    if (_hits.length > 10000) {
      _hits.removeWhere((_, v) => v.last.isBefore(from));
    }
    final hits = _hits.putIfAbsent(key, () => [])
      ..removeWhere((x) => x.isBefore(from));
    if (hits.length >= max) return false;
    hits.add(t);
    return true;
  }
}
