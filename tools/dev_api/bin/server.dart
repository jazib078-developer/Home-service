import 'dart:io';

import 'package:home_service_dev_api/dev_api_server.dart';

Future<void> main(List<String> args) async {
  final portEnv = Platform.environment['PORT'];
  final port = int.tryParse(portEnv ?? '') ?? 8085;
  final dbFile = File('tools/dev_api/data/dev_db.json');

  final server = DevApiServer(storageFile: dbFile);
  await server.start(address: InternetAddress.anyIPv4, port: port);

  stdout.writeln(
    'Home Service Dev API listening on http://localhost:${server.port} (DB: ${dbFile.path})',
  );
  stdout.writeln('Demo OTP code: 123456 | Seeded Admin: 0307-9441652');

  await ProcessSignal.sigint.watch().first;
  await server.stop();
}
