import 'package:firebase_auth/firebase_auth.dart';

/// Незмінна модель користувача для UI. Ізолює екрани від типів Firebase.
class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = false,
    this.providerIds = const [],
  });

  factory AppUser.fromFirebase(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      providerIds: [for (final info in user.providerData) info.providerId],
    );
  }

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;
  final List<String> providerIds;

  bool get hasPassword => providerIds.contains('password');
  bool get hasGoogle => providerIds.contains('google.com');

  /// Ім'я для відображення: displayName, інакше частина email до «@».
  String get shownName {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'User';
  }
}
