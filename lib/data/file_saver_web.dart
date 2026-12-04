import 'dart:js_interop';
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;

Future<String?> saveReportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor =
      web.document.createElement('a') as web.HTMLAnchorElement
        ..href = url
        ..download = fileName
        ..style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return fileName;
}

Future<bool> shareReportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  required String subject,
  String? text,
}) async {
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(bytes, mimeType: mimeType, name: fileName),
      ],
      subject: subject,
      text: text ?? subject,
    ),
  );
  if (result.status == ShareResultStatus.unavailable) {
    await saveReportFile(fileName: fileName, bytes: bytes, mimeType: mimeType);
    return false;
  }
  return true;
}
