import 'dart:io';
import 'dart:typed_data';

/// Saves exported RFC 5545 .ics bytes into the user's Downloads folder (or system temp).
Future<String?> saveCalendarIcsBytes(Uint8List bytes, String fileName) async {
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

/// Opens Google Calendar in the system default browser on desktop platforms.
Future<bool> openExternalCalendarUrl(String url) async {
  try {
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', url]);
      return true;
    }
    if (Platform.isMacOS) {
      await Process.run('open', [url]);
      return true;
    }
    if (Platform.isLinux) {
      await Process.run('xdg-open', [url]);
      return true;
    }
  } catch (_) {
    return false;
  }
  return false;
}
