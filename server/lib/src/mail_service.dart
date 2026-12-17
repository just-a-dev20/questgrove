import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

import 'config.dart';

typedef SendMail =
    Future<void> Function(String to, String subject, String text);

SendMail? smtpSender(Config c) {
  if (!c.mailEnabled) return null;
  final server = SmtpServer(
    c.smtpHost!,
    port: c.smtpPort,
    username: c.smtpUser,
    password: c.smtpPassword,
    ssl: c.smtpPort == 465,
  );
  return (to, subject, text) async {
    final message = Message()
      ..from = Address(c.mailFrom!, 'Questgrove')
      ..recipients.add(to)
      ..subject = subject
      ..text = text;
    await send(message, server);
  };
}
