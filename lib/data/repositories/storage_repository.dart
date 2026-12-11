import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Помилка роботи з файловим сховищем (текст зрозумілий користувачу).
class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => 'StorageException: $message';
}

/// Зображення, вибране користувачем (байти + MIME-тип).
class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.contentType,
    required this.name,
  });

  final Uint8List bytes;
  final String contentType;
  final String name;

  String get extension {
    switch (contentType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }
}

/// Контракт хмарного файлового сховища.
abstract interface class StorageRepository {
  /// Завантажує зображення за шляхом [path] і повертає посилання для показу.
  Future<String> uploadImage(String path, PickedImage image);

  /// Видаляє файл (відсутній файл не вважається помилкою).
  Future<void> delete(String path);
}

/// Реалізація на основі Firebase Cloud Storage.
class FirebaseStorageRepository implements StorageRepository {
  FirebaseStorageRepository({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  Future<String> uploadImage(String path, PickedImage image) async {
    try {
      final ref = _storage.ref().child(path);
      await ref.putData(
        image.bytes,
        SettableMetadata(contentType: image.contentType),
      );
      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw StorageException(
        e.code == 'unauthorized'
            ? 'You do not have permission to upload this file.'
            : 'Could not upload the image. Please try again.',
      );
    }
  }

  @override
  Future<void> delete(String path) async {
    try {
      await _storage.ref().child(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        throw const StorageException('Could not delete the image.');
      }
    }
  }
}
