import 'dart:async';
import 'dart:typed_data';

import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/models/integration_settings.dart';
import 'package:ficshelf/services/kindle_email_sender.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:injectable/injectable.dart';

typedef KindleEmailSender =
    Future<void> Function(KindleEmailPayload payload, KindleSmtpConfig config);

class KindleEmailPayload {
  final String from;
  final String to;
  final String subject;
  final String text;
  final Uint8List attachmentBytes;
  final String attachmentFileName;
  final String attachmentContentType;

  const KindleEmailPayload({
    required this.from,
    required this.to,
    required this.subject,
    required this.text,
    required this.attachmentBytes,
    required this.attachmentFileName,
    required this.attachmentContentType,
  });
}

class KindleSmtpConfig {
  final String host;
  final int port;
  final SmtpSecurity security;
  final String username;
  final String password;

  const KindleSmtpConfig({
    required this.host,
    required this.port,
    required this.security,
    required this.username,
    required this.password,
  });
}

@singleton
class KindleEmailService {
  final Settings _settings;
  final KindleEmailSender _send;

  KindleEmailService({required Settings settings, KindleEmailSender? send})
    : _settings = settings,
      _send = send ?? createKindleEmailSender();

  @factoryMethod
  static KindleEmailService create(Settings settings) => KindleEmailService(settings: settings);

  Future<void> sendFic(DownloadedFic download, Fic fic) async {
    final settings = _settings.kindleEmail.value;
    final password = await _settings.readKindlePassword();
    validateSettings(settings, password: password);

    await _send(
      buildPayload(download, fic, settings),
      KindleSmtpConfig(
        host: settings.smtpHost,
        port: settings.smtpPort,
        security: settings.smtpSecurity,
        username: settings.senderEmail,
        password: password!,
      ),
    );
  }

  KindleEmailPayload buildPayload(DownloadedFic download, Fic fic, KindleEmailSettings settings) {
    return KindleEmailPayload(
      from: settings.senderEmail,
      to: settings.kindleEmail,
      subject: fic.title,
      text: 'Sent from FicShelf.',
      attachmentBytes: download.bytes,
      attachmentFileName: download.fileName,
      attachmentContentType: 'application/epub+zip',
    );
  }

  void validateSettings(KindleEmailSettings settings, {String? password}) {
    if (settings.senderEmail.trim().isEmpty) {
      throw StateError('Kindle sender email is not configured.');
    }
    if (settings.smtpHost.trim().isEmpty) {
      throw StateError('Kindle SMTP host is not configured.');
    }
    if (settings.smtpPort <= 0) {
      throw StateError('Kindle SMTP port is invalid.');
    }
    if (settings.kindleEmail.trim().isEmpty) {
      throw StateError('Kindle email address is not configured.');
    }
    if (password == null || password.trim().isEmpty) {
      throw StateError('Kindle SMTP password is not configured.');
    }
  }
}
