import 'package:cloud_firestore/cloud_firestore.dart';

import 'entity_repository.dart';
import 'firestore_codecs.dart';

/// Універсальний репозиторій колекції Cloud Firestore.
///
/// Документи зберігаються в підколекції користувача:
/// `users/{uid}/{collectionName}/{id}`. Завдяки цьому правила безпеки
/// можуть надавати доступ лише власнику даних.
class FirestoreRepository<T extends Entity> implements EntityRepository<T> {
  FirestoreRepository({
    required this.collectionName,
    required this.codec,
    required this.uidProvider,
    FirebaseFirestore? firestore,
  }) : _db = firestore ?? FirebaseFirestore.instance;

  final String collectionName;
  final FirestoreCodec<T> codec;

  /// Повертає uid поточного користувача (або `null`, якщо не увійшов).
  final String? Function() uidProvider;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _collection {
    final uid = uidProvider();
    if (uid == null) throw StateError('User is not signed in');
    return _db.collection('users').doc(uid).collection(collectionName);
  }

  @override
  Future<List<T>> fetchAll() async {
    final snapshot = await _collection.get();
    return [for (final doc in snapshot.docs) codec.fromMap(doc.id, doc.data())];
  }

  /// Підписка на колекцію: Firestore надсилає новий знімок після кожної
  /// зміни (в тому числі зроблених з іншого пристрою).
  @override
  Stream<List<T>> watchAll() {
    try {
      return _collection.snapshots().map(
            (snapshot) => [
              for (final doc in snapshot.docs) codec.fromMap(doc.id, doc.data()),
            ],
          );
    } catch (error) {
      return Stream<List<T>>.error(error);
    }
  }

  @override
  Future<void> create(T item) {
    return _collection.doc(item.id).set({
      ...codec.toMap(item),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> update(T item) {
    return _collection.doc(item.id).update({
      ...codec.toMap(item),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> delete(String id) => _collection.doc(id).delete();
}
