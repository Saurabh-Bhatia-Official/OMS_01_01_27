import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class PickedFilePayload {
  final String name;
  final Uint8List bytes;

  const PickedFilePayload({required this.name, required this.bytes});
}

/// Picks a single image or document across web, desktop, and mobile using file_picker v13+.
Future<PickedFilePayload?> pickSingleFilePayload({required bool isImage}) async {
  final picked = await FilePicker.pickFile(
    type: isImage ? FileType.image : FileType.custom,
    allowedExtensions: isImage ? null : const ['pdf', 'doc', 'docx', 'txt', 'csv'],
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  return PickedFilePayload(name: picked.name, bytes: bytes);
}
