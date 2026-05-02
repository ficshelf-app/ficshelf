import 'dart:typed_data';

import 'package:ficshelf/models/integration_settings.dart';
import 'package:ficshelf/services/kindle_email_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_harness.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('KindleEmailService', () {
    test('validates required settings', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      final service = KindleEmailService(settings: settings);

      expect(
        () => service.validateSettings(KindleEmailSettings.empty, password: null),
        throwsStateError,
      );
    });

    test('builds SMTP message with EPUB attachment', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      final service = KindleEmailService(settings: settings);

      final payload = service.buildPayload(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(title: 'Fic'),
        const KindleEmailSettings(
          senderEmail: 'sender@example.com',
          smtpHost: 'smtp.example.com',
          smtpPort: 587,
          smtpSecurity: .startTls,
          kindleEmail: 'kindle@example.com',
          hasPassword: true,
        ),
      );

      expect(payload.from, 'sender@example.com');
      expect(payload.to, 'kindle@example.com');
      expect(payload.subject, 'Fic');
      expect(payload.attachmentFileName, 'Fic.epub');
      expect(payload.attachmentContentType, 'application/epub+zip');
    });

    test('sends using configured custom SMTP server', () async {
      final settings = Settings(
        localAuth: TestLocalAuthentication(false),
        secureStore: TestSecureSettingsStore(),
      );
      await settings.initialize();
      await settings.saveKindleEmailSettings(
        const KindleEmailSettings(
          senderEmail: 'sender@example.com',
          smtpHost: 'smtp.example.com',
          smtpPort: 465,
          smtpSecurity: .ssl,
          kindleEmail: 'kindle@example.com',
          hasPassword: false,
        ),
        password: 'password',
      );
      KindleEmailPayload? sentPayload;
      KindleSmtpConfig? sentConfig;
      final service = KindleEmailService(
        settings: settings,
        send: (payload, config) async {
          sentPayload = payload;
          sentConfig = config;
        },
      );

      await service.sendFic(
        DownloadedFic(bytes: Uint8List.fromList([1, 2, 3]), fileName: 'Fic.epub'),
        createTestFic(title: 'Fic'),
      );

      expect(sentPayload?.subject, 'Fic');
      expect(sentConfig?.host, 'smtp.example.com');
      expect(sentConfig?.port, 465);
      expect(sentConfig?.security, SmtpSecurity.ssl);
      expect(sentConfig?.username, 'sender@example.com');
      expect(sentConfig?.password, 'password');
    });
  });
}
