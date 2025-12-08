class Urls {
  final String epub;
  final String html;
  final String mobi;
  final String pdf;

  Urls({
    required this.epub,
    required this.html,
    required this.mobi,
    required this.pdf,
  });

  factory Urls.fromJson(Map<String, dynamic> json) => Urls(
    epub: json["epub"],
    html: json["html"],
    mobi: json["mobi"],
    pdf: json["pdf"],
  );

  Map<String, dynamic> toJson() => {
    "epub": epub,
    "html": html,
    "mobi": mobi,
    "pdf": pdf,
  };
}
