import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

class DownloadedFic {
  const new({required this.bytes, required this.fileName});
  final Uint8List bytes;
  final String fileName;
}

typedef FicFileSaver = Future<String?> Function({
  required String name,
  required Uint8List bytes,
  required String fileExtension,
});

String savedLocation(String path, String fileName) {
  final uri = Uri.tryParse(path);
  if (uri == null || uri.isScheme('content')) return fileName;
  return uri.isScheme('file') ? uri.toFilePath() : path;
}

Future<String?> platformFileSave({
  required String name,
  required Uint8List bytes,
  required String fileExtension,
  MimeType mimeType = .epub,
}) {
  final save = kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs;
  return save(name: name, bytes: bytes, fileExtension: fileExtension, mimeType: mimeType);
}
