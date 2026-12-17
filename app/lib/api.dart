import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.code);
  final String code;
}

/// Checks a server address. Plain http is only for the own network, because
/// passwords would otherwise cross the internet unprotected.
String normalizeServer(String input) {
  var text = input.trim();
  if (text.isEmpty) return '';
  if (!text.contains('://')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    throw const ApiException('invalid_address');
  }
  if (uri.scheme != 'https' &&
      !(uri.scheme == 'http' && isLocalHost(uri.host))) {
    throw const ApiException('invalid_address');
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
  ).toString();
}

bool isLocalHost(String host) {
  if (!host.contains('.') && !host.contains(':')) return true;
  if (host.endsWith('.local') || host.endsWith('.lan')) return true;
  final parts = host.split('.').map(int.tryParse).toList();
  if (parts.length != 4 || parts.contains(null)) return false;
  final a = parts[0]!, b = parts[1]!;
  return a == 127 ||
      a == 10 ||
      (a == 192 && b == 168) ||
      (a == 172 && b >= 16 && b < 32);
}

class Api {
  Api(this.server, this.token, [http.Client? client])
    : _client = client ?? http.Client();
  final String server;
  final String? token;
  final http.Client _client;

  Future<Map<String, dynamic>> call(
    String method,
    String path, [
    Object? body,
    Duration timeout = const Duration(seconds: 20),
  ]) async {
    if (server.isEmpty) throw const ApiException('no_server');
    final http.Response res;
    try {
      final request = http.Request(method, Uri.parse('$server/v1/$path'))
        ..followRedirects = false
        ..headers['accept'] = 'application/json';
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      if (body != null) {
        request
          ..headers['content-type'] = 'application/json; charset=utf-8'
          ..body = jsonEncode(body);
      }
      res = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on Exception {
      throw const ApiException('offline');
    }
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('not_questgrove');
    }
    if (res.statusCode >= 300) {
      throw ApiException(json['error'] as String? ?? 'unknown');
    }
    return json;
  }
}
