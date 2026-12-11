import 'package:flutter/foundation.dart';

import 'package:apartment_renovation_planner/data/models/expense.dart';
import 'package:apartment_renovation_planner/data/models/project.dart';
import 'package:apartment_renovation_planner/data/repositories/entity_repository.dart';
import 'package:apartment_renovation_planner/data/repositories/storage_repository.dart';

import 'collection_provider.dart';
import 'expenses_provider.dart';
import 'projects_provider.dart';

/// Максимальний розмір зображення, що завантажується у Storage.
const maxUploadBytes = 5 * 1024 * 1024;

enum EditorStatus { idle, saving, success, error }

/// Стан форми створення/редагування/видалення об'єкта.
/// Екран лише надсилає дані та реагує на [status] і [error].
class EntityEditorProvider<T extends Entity> extends ChangeNotifier {
  EntityEditorProvider(this.collection);

  final CollectionProvider<T> collection;

  EditorStatus _status = EditorStatus.idle;
  String? _error;
  String _message = 'Saving…';

  EditorStatus get status => _status;
  bool get isSaving => _status == EditorStatus.saving;
  String? get error => _error;

  /// Підпис поточного етапу (для кнопки та індикатора).
  String get message => _message;

  /// Створює ([isNew]) або оновлює об'єкт. Повертає `true` при успіху.
  Future<bool> save(T item, {required bool isNew}) {
    return run('Saving…', () async {
      if (isNew) {
        await collection.add(item);
      } else {
        await collection.update(item);
      }
    });
  }

  Future<bool> delete(String id) {
    return run('Deleting…', () => collection.remove(id));
  }

  /// Виконує дію зі станами saving → success/error.
  @protected
  Future<bool> run(String message, Future<void> Function() action) async {
    if (_status == EditorStatus.saving) return false;
    _status = EditorStatus.saving;
    _message = message;
    _error = null;
    notifyListeners();
    try {
      await action();
      _status = EditorStatus.success;
      notifyListeners();
      return true;
    } on DataException catch (e) {
      _fail(e.message);
    } on StorageException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong. Please try again.');
    }
    return false;
  }

  /// Дозволяє підкласам змінити підпис етапу.
  @protected
  void setMessage(String message) {
    _message = message;
    notifyListeners();
  }

  void _fail(String message) {
    _status = EditorStatus.error;
    _error = message;
    notifyListeners();
  }
}

/// Редактор проєкту: додатково завантажує обкладинку у хмарне сховище
/// й зберігає посилання на неї в документі Firestore.
class ProjectEditorProvider extends EntityEditorProvider<Project> {
  ProjectEditorProvider(
    ProjectsProvider projects,
    this._storage,
    this._uidProvider,
  ) : super(projects);

  static const maxImageBytes = maxUploadBytes;

  final StorageRepository _storage;
  final String? Function() _uidProvider;

  /// Зберігає проєкт. [cover] — нова обкладинка, [removeCover] — прибрати
  /// поточну. Спочатку файл потрапляє у Storage, потім метадані — у Firestore.
  Future<bool> saveProject(
    Project project, {
    required bool isNew,
    Project? previous,
    PickedImage? cover,
    bool removeCover = false,
  }) {
    return run('Saving…', () async {
      var result = project;
      if (cover != null) {
        if (cover.bytes.length > maxImageBytes) {
          throw const StorageException('The image is too large (max 5 MB).');
        }
        final uid = _uidProvider();
        if (uid == null) throw const StorageException('You are not signed in.');
        setMessage('Uploading image…');
        final path = 'users/$uid/projects/${project.id}/cover.${cover.extension}';
        final url = await _storage.uploadImage(path, cover);
        result = project.copyWith(coverUrl: url, coverPath: path);
        setMessage('Saving…');
      } else if (removeCover) {
        result = project.copyWith(clearCover: true);
      }

      if (isNew) {
        await collection.add(result);
      } else {
        await collection.update(result);
      }

      // Старий файл видаляємо після успішного збереження метаданих.
      final oldPath = previous?.coverPath;
      if (oldPath != null && oldPath != result.coverPath) {
        await _storage.delete(oldPath);
      }
    });
  }

  /// Видаляє проєкт разом з файлом обкладинки.
  Future<bool> deleteProject(Project project) {
    return run('Deleting…', () async {
      await collection.remove(project.id);
      final path = project.coverPath;
      if (path != null) await _storage.delete(path);
    });
  }
}

/// Редактор витрати: додатково завантажує фото чека у Firebase Storage
/// й зберігає посилання на нього в документі Firestore.
class ExpenseEditorProvider extends EntityEditorProvider<Expense> {
  ExpenseEditorProvider(
    ExpensesProvider expenses,
    this._storage,
    this._uidProvider,
  ) : super(expenses);

  final StorageRepository _storage;
  final String? Function() _uidProvider;

  /// Зберігає витрату. [receipt] - нове фото чека, [removeReceipt] -
  /// прибрати поточне. Спочатку файл потрапляє у Storage, потім метадані
  /// (url і шлях файлу) - у Firestore.
  Future<bool> saveExpense(
    Expense expense, {
    required bool isNew,
    Expense? previous,
    PickedImage? receipt,
    bool removeReceipt = false,
  }) {
    return run('Saving…', () async {
      var result = expense;
      if (receipt != null) {
        if (receipt.bytes.length > maxUploadBytes) {
          throw const StorageException('The image is too large (max 5 MB).');
        }
        final uid = _uidProvider();
        if (uid == null) throw const StorageException('You are not signed in.');
        setMessage('Uploading receipt…');
        final path =
            'users/$uid/expenses/${expense.id}/receipt.${receipt.extension}';
        final url = await _storage.uploadImage(path, receipt);
        result = expense.copyWith(receiptUrl: url, receiptPath: path);
        setMessage('Saving…');
      } else if (removeReceipt) {
        result = expense.copyWith(clearReceipt: true);
      }

      if (isNew) {
        await collection.add(result);
      } else {
        await collection.update(result);
      }

      final oldPath = previous?.receiptPath;
      if (oldPath != null && oldPath != result.receiptPath) {
        await _storage.delete(oldPath);
      }
    });
  }

  /// Видаляє витрату разом із файлом чека.
  Future<bool> deleteExpense(Expense expense) {
    return run('Deleting…', () async {
      await collection.remove(expense.id);
      final path = expense.receiptPath;
      if (path != null) await _storage.delete(path);
    });
  }
}
