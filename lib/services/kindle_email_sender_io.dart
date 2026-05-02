import 'package:ficshelf/models/integration_settings.dart';
import 'package:ficshelf/services/kindle_email_service.dart';
import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';

KindleEmailSender createKindleEmailSender() {
  return (payload, config) async {
    final smtpServer = SmtpServer(
      config.host,
      port: config.port,
      username: config.username,
      password: config.password,
      ssl: config.security == SmtpSecurity.ssl,
      allowInsecure: config.security == SmtpSecurity.insecure,
    );
    final message = mailer.Message()
      ..from = payload.from
      ..recipients = [payload.to]
      ..subject = payload.subject
      ..text = payload.text
      ..attachments = [
        mailer.StreamAttachment(
          Stream.value(payload.attachmentBytes),
          payload.attachmentContentType,
          fileName: payload.attachmentFileName,
        ),
      ];

    await mailer.send(message, smtpServer);
  };
}
