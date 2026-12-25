import 'dart:io';
import 'dart:typed_data';

/// Saves downloaded invoice PDF bytes to the user's Downloads or temp directory on desktop/mobile.
Future<String?> saveInvoicePdfBytes(Uint8List bytes, String fileName) async {
  final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final env = Platform.environment;
  Directory targetDir = Directory.systemTemp;
  final home = env['USERPROFILE'] ?? env['HOME'];
  if (home != null && home.isNotEmpty) {
    final downloads = Directory('$home${Platform.pathSeparator}Downloads');
    if (downloads.existsSync()) {
      targetDir = downloads;
    }
  }
  final file = File('${targetDir.path}${Platform.pathSeparator}$safeName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
