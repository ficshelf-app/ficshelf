import 'dart:convert';

import 'package:fic_tracker/models/hashes.dart';
import 'package:fic_tracker/models/meta.dart';
import 'package:fic_tracker/models/urls.dart';

Fic ficFromJson(String str) => Fic.fromJson(json.decode(str));

String ficToJson(Fic data) => json.encode(data.toJson());

class Fic {
  final String epubUrl;
  final int err;
  final List<dynamic> fixits;
  final Hashes hashes;
  final String htmlUrl;
  final String info;
  final Meta meta;
  final String mobiUrl;
  final List<dynamic> notes;
  final String pdfUrl;
  final String q;
  final String slug;
  final String urlId;
  final Urls urls;

  Fic({
    required this.epubUrl,
    required this.err,
    required this.fixits,
    required this.hashes,
    required this.htmlUrl,
    required this.info,
    required this.meta,
    required this.mobiUrl,
    required this.notes,
    required this.pdfUrl,
    required this.q,
    required this.slug,
    required this.urlId,
    required this.urls,
  });

  factory Fic.fromJson(Map<String, dynamic> json) => Fic(
    epubUrl: json["epub_url"],
    err: json["err"],
    fixits: List<dynamic>.from(json["fixits"].map((x) => x)),
    hashes: Hashes.fromJson(json["hashes"]),
    htmlUrl: json["html_url"],
    info: json["info"],
    meta: Meta.fromJson(json["meta"]),
    mobiUrl: json["mobi_url"],
    notes: List<dynamic>.from(json["notes"].map((x) => x)),
    pdfUrl: json["pdf_url"],
    q: json["q"],
    slug: json["slug"],
    urlId: json["urlId"],
    urls: Urls.fromJson(json["urls"]),
  );

  Map<String, dynamic> toJson() => {
    "epub_url": epubUrl,
    "err": err,
    "fixits": List<dynamic>.from(fixits.map((x) => x)),
    "hashes": hashes.toJson(),
    "html_url": htmlUrl,
    "info": info,
    "meta": meta.toJson(),
    "mobi_url": mobiUrl,
    "notes": List<dynamic>.from(notes.map((x) => x)),
    "pdf_url": pdfUrl,
    "q": q,
    "slug": slug,
    "urlId": urlId,
    "urls": urls.toJson(),
  };
}
