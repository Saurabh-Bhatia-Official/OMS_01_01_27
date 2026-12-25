import 'dart:typed_data';

/// Fallback saver for web/unsupported targets (returns null so the caller can show a message).
Future<String?> saveInvoicePdfBytes(Uint8List bytes, String fileName) async {
  return null;
}
