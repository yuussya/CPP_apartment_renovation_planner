import 'package:firebase_auth/firebase_auth.dart';

/// Помилка автентифікації з повідомленням, зрозумілим користувачу.
/// Технічний текст винятку Firebase до інтерфейсу не потрапляє.
class AuthException implements Exception {
  const AuthException(
    this.message, {
    this.code = 'unknown',
    this.requiresRecentLogin = false,
    this.cancelled = false,
  });

  factory AuthException.fromFirebase(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return AuthException('Enter a valid email address.', code: e.code);
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return AuthException(
          'Could not sign in. Check your email and password.',
          code: e.code,
        );
      case 'user-disabled':
        return AuthException('This account has been disabled.', code: e.code);
      case 'email-already-in-use':
        return AuthException(
          'An account with this email already exists. Try signing in instead.',
          code: e.code,
        );
      case 'weak-password':
        return AuthException(
          'The password is too weak. Use at least 8 characters with letters and digits.',
          code: e.code,
        );
      case 'too-many-requests':
        return AuthException(
          'Too many attempts. Please wait a moment and try again.',
          code: e.code,
        );
      case 'network-request-failed':
        return AuthException(
          'Network error. Check your connection and try again.',
          code: e.code,
        );
      case 'requires-recent-login':
        return AuthException(
          'For security, please sign out, sign in again and repeat this action.',
          code: e.code,
          requiresRecentLogin: true,
        );
      case 'operation-not-allowed':
        return AuthException(
          'This sign-in method is not enabled for the project.',
          code: e.code,
        );
      case 'account-exists-with-different-credential':
        return AuthException(
          'An account with this email already uses another sign-in method. '
          'Sign in with it first, then link Google in Settings.',
          code: e.code,
        );
      case 'credential-already-in-use':
      case 'provider-already-linked':
        return AuthException(
          'This sign-in method is already linked to an account.',
          code: e.code,
        );
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-canceled':
      case 'canceled':
        return AuthException(
          'Sign-in was cancelled.',
          code: e.code,
          cancelled: true,
        );
      case 'popup-blocked':
        return AuthException(
          'The sign-in pop-up was blocked by the browser. Allow pop-ups and retry.',
          code: e.code,
        );
      default:
        return AuthException(
          'Something went wrong. Please try again.',
          code: e.code,
        );
    }
  }

  final String message;
  final String code;

  /// Firebase вимагає свіжого входу (`requires-recent-login`).
  final bool requiresRecentLogin;

  /// Користувач сам закрив вікно входу — це не помилка для показу.
  final bool cancelled;

  @override
  String toString() => 'AuthException($code): $message';
}
