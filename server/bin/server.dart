import 'dart:async';
import 'dart:io';

import 'package:grove_server/grove_server.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main(List<String> args) async {
  final Config config;
  try {
    config = Config.fromEnvironment();
  } on FormatException catch (e) {
    stderr.writeln('Configuration error: ${e.message}');
    exit(64);
  }
  if (args.contains('--health')) exit(await _healthy(config.port) ? 0 : 1);
  final grove = GroveServer(config);
  grove.housekeeping();
  final http = await io.serve(
    grove.handler,
    InternetAddress.anyIPv4,
    config.port,
    poweredByHeader: null,
  );
  final timer = Timer.periodic(
    const Duration(hours: 1),
    (_) => grove.housekeeping(),
  );
  stdout.writeln(
    'Questgrove server on port ${http.port}. '
    'Coach: ${config.openRouterKey == null ? 'off' : config.openRouterModel}. '
    'Mail: ${config.mailEnabled ? 'on' : 'off'}.',
  );

  Future<void> stop(ProcessSignal _) async {
    timer.cancel();
    await http.close();
    grove.close();
    exit(0);
  }

  ProcessSignal.sigterm.watch().listen(stop);
  ProcessSignal.sigint.watch().listen(stop);
}

/// Used by the container's health check.
Future<bool> _healthy(int port) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final request = await client.get('127.0.0.1', port, '/healthz');
    return (await request.close()).statusCode == 200;
  } on Exception {
    return false;
  } finally {
    client.close(force: true);
  }
}
