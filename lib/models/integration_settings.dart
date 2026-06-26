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


