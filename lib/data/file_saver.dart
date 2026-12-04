import 'dart:typed_data';
import 'file_saver_io.dart' if (dart.library.js_interop) 'file_saver_web.dart'
    as impl;

Future<String?> saveReportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) => impl.saveReportFile(fileName: fileName, bytes: bytes, mimeType: mimeType);

Future<bool> shareReportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  required String subject,
  String? text,
}) => impl.shareReportFile(
  fileName: fileName,
  bytes: bytes,
  mimeType: mimeType,
  subject: subject,
  text: text,
);
