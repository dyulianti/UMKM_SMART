import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<String?> saveReportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final uri = await FilePicker.saveFile(
    dialogTitle: 'Simpan laporan spreadsheet',
    fileName: fileName,
    bytes: bytes,
    mimeType: mimeType,
  );
  if (uri == null) return null;
  if (uri.scheme == 'file') {
    final file = File.fromUri(uri);
    if (!await file.exists() || await file.length() == 0) {
      await file.writeAsBytes(bytes, flush: true);
    }
    return file.path;
  }
  return fileName;
}

Future<bool> shareReportFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  required String subject,
  String? text,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  final result = await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: mimeType, name: fileName)],
      subject: subject,
      text: text ?? subject,
    ),
  );
  return result.status != ShareResultStatus.unavailable;
}
