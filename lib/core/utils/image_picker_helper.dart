import 'package:image_picker/image_picker.dart';

import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';

/// Відкриває галерею (або вибір файлу у вебі) і повертає вибране зображення.
/// Повертає `null`, якщо користувач скасував вибір.
Future<PickedImage?> pickImageFromGallery() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 85,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  return PickedImage(
    bytes: bytes,
    contentType: _contentType(file),
    name: file.name,
  );
}

String _contentType(XFile file) {
  final mime = file.mimeType;
  if (mime != null && mime.startsWith('image/')) return mime;
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
