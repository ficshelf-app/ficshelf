enum SmtpSecurity {
  startTls,
  ssl,
  insecure;

  static SmtpSecurity fromName(String? name) {
    return SmtpSecurity.values.where((value) => value.name == name).firstOrNull ?? .startTls;
  }

  String get label {
    return switch (this) {
      .startTls => 'STARTTLS',
      .ssl => 'SSL/TLS',
      .insecure => 'Insecure',
    };
  }
}

class BookFusionSettings {
  final bool hasApiKey;

  const BookFusionSettings({required this.hasApiKey});

  static const empty = BookFusionSettings(hasApiKey: false);
}

class Ao3Settings {
  final bool hasSession;

  const Ao3Settings({required this.hasSession});

  static const empty = Ao3Settings(hasSession: false);
}

class KindleEmailSettings {
  final String senderEmail;
  final String smtpHost;
  final int smtpPort;
  final SmtpSecurity smtpSecurity;
  final String kindleEmail;
  final bool hasPassword;

  const KindleEmailSettings({
    required this.senderEmail,
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpSecurity,
    required this.kindleEmail,
    required this.hasPassword,
  });

  static const empty = KindleEmailSettings(
    senderEmail: '',
    smtpHost: '',
    smtpPort: 587,
    smtpSecurity: .startTls,
    kindleEmail: '',
    hasPassword: false,
  );

  bool get isConfigured {
    return senderEmail.trim().isNotEmpty &&
        smtpHost.trim().isNotEmpty &&
        smtpPort > 0 &&
        kindleEmail.trim().isNotEmpty &&
        hasPassword;
  }

  KindleEmailSettings copyWith({
    String? senderEmail,
    String? smtpHost,
    int? smtpPort,
    SmtpSecurity? smtpSecurity,
    String? kindleEmail,
    bool? hasPassword,
  }) {
    return KindleEmailSettings(
      senderEmail: senderEmail ?? this.senderEmail,
      smtpHost: smtpHost ?? this.smtpHost,
      smtpPort: smtpPort ?? this.smtpPort,
      smtpSecurity: smtpSecurity ?? this.smtpSecurity,
      kindleEmail: kindleEmail ?? this.kindleEmail,
      hasPassword: hasPassword ?? this.hasPassword,
    );
  }
}
