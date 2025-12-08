class Hashes {
  final String epub;

  Hashes({required this.epub});

  factory Hashes.fromJson(Map<String, dynamic> json) =>
      Hashes(epub: json["epub"]);

  Map<String, dynamic> toJson() => {"epub": epub};
}
