import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

class DownloadedFic {
  final Uint8List bytes;
  final String fileName;

  const DownloadedFic({required this.bytes, required this.fileName});
}

typedef FicFileSaver =
    Future<String?> Function({
      required String name,
      required Uint8List bytes,
      required String fileExtension,
    });

Future<String?> platformFileSave({
  required String name,
  required Uint8List bytes,
  required String fileExtension,
}) {
  final save = kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs;
  return save(name: name, bytes: bytes, fileExtension: fileExtension, mimeType: .epub);
}
