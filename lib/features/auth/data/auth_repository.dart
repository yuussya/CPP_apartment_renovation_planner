import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'app_user.dart';
import 'auth_exception.dart';

/// Єдина точка взаємодії застосунку з Firebase Authentication.
/// Екрани працюють лише з цим класом, моделлю [AppUser] і [AuthException].
class AuthRepository {
  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  // Стан

  /// Поточний користувач (null, якщо не авторизований).
  AppUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : AppUser.fromFirebase(user);
  }

  /// Змінюється при вході/виході та оновленні профілю.
  Stream<AppUser?> get userChanges => _auth
      .userChanges()
      .map((user) => user == null ? null : AppUser.fromFirebase(user));

  /// Відновлення сеансу: чекає, поки Firebase прочитає збережений сеанс.
  Future<AppUser?> restoreSession() async {
    final user = await _auth.authStateChanges().first;
    return user == null ? null : AppUser.fromFirebase(user);
  }

  // Реєстрація та вхід

  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) {
    return _guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) return;
      if (displayName != null && displayName.trim().isNotEmpty) {
        await user.updateDisplayName(displayName.trim());
      }
      try {
        await user.sendEmailVerification();
      } on FirebaseAuthException {
        // Лист підтвердження не є критичним для реєстрації.
      }
      await user.reload();
    });
  }

  Future<void> signIn({
    required String email,
    required String password,
    bool rememberMe = true,
  }) {
    return _guard(() async {
      if (kIsWeb) {
        await _auth.setPersistence(
          rememberMe ? Persistence.LOCAL : Persistence.SESSION,
        );
      }
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  Future<void> signInWithGoogle() {
    return _guard(() async {
      final provider = GoogleAuthProvider();
      if (kIsWeb) {
        await _auth.signInWithPopup(provider);
      } else {
        await _auth.signInWithProvider(provider);
      }
    });
  }

  Future<void> signOut() => _guard(() => _auth.signOut());

  // Відновлення пароля

  Future<void> sendPasswordResetEmail({required String email}) {
    return _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  Future<void> sendEmailVerification() {
    return _guard(() => _requireUser().sendEmailVerification());
  }

  // Профіль

  Future<void> updateDisplayName(String name) {
    return _guard(() async {
      final user = _requireUser();
      await user.updateDisplayName(name.trim());
      await user.reload();
    });
  }

  /// Зберігає лише HTTPS-посилання на фото (не завантажує файл).
  /// `null` або порожній рядок прибирають фото.
  Future<void> updatePhotoUrl(String? url) {
    return _guard(() async {
      final user = _requireUser();
      final value = (url == null || url.trim().isEmpty) ? null : url.trim();
      await user.updatePhotoURL(value);
      await user.reload();
    });
  }

  /// Зміна пароля: спершу повторна автентифікація поточним паролем,
  /// потім `updatePassword`. Якщо Firebase все одно повертає
  /// `requires-recent-login`, [AuthException.requiresRecentLogin] = true.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(() async {
      final user = _requireUser();
      final email = user.email;
      if (email == null) {
        throw const AuthException(
          'Password change is not available for this account.',
          code: 'no-email',
        );
      }
      try {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: currentPassword),
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          throw AuthException(
            'The current password is incorrect.',
            code: e.code,
          );
        }
        rethrow;
      }
      await user.updatePassword(newPassword);
    });
  }

  // Зв'язування способів входу

  /// Додає вхід через Google до поточного облікового запису.
  Future<void> linkGoogle() {
    return _guard(() async {
      final user = _requireUser();
      final provider = GoogleAuthProvider();
      if (kIsWeb) {
        await user.linkWithPopup(provider);
      } else {
        await user.linkWithProvider(provider);
      }
      await user.reload();
    });
  }

  // Службове

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'You are not signed in. Please sign in again.',
        code: 'no-current-user',
      );
    }
    return user;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromFirebase(e);
    } on Exception {
      throw const AuthException('Something went wrong. Please try again.');
    }
  }
}
