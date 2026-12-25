import 'dart:typed_data';

/// Fallback helper for web/unsupported platforms (returns null so the UI informs the user).
Future<String?> saveCalendarIcsBytes(Uint8List bytes, String fileName) async {
  return null;
}

/// Fallback URL opener for web/unsupported platforms.
Future<bool> openExternalCalendarUrl(String url) async {
  return false;
}
