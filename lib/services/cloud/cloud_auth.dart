import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

/// The signed-in account, independent of Firebase types.
class CloudUser {
  const CloudUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.providers = const [],
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;

  /// Sign-in methods, e.g. `password`, `google.com`.
  final List<String> providers;

  String get label => (displayName != null && displayName!.trim().isNotEmpty) ? displayName! : (email ?? 'Your account');

  String get initial => label.trim().isEmpty ? '?' : label.trim()[0].toUpperCase();

  @override
  bool operator ==(Object other) =>
      other is CloudUser &&
      other.uid == uid &&
      other.email == email &&
      other.displayName == displayName &&
      other.photoUrl == photoUrl;

  @override
  int get hashCode => Object.hash(uid, email, displayName, photoUrl);
}

/// Optional sign-in. Every method returns null on success or a message to
/// show the user. A cancelled Google sign-in returns [cancelled].
abstract class CloudAuth {
  static const cancelled = '__cancelled__';

  /// False when cloud features can't run here (Linux, or Firebase failed).
  bool get available;

  /// Whether "Continue with Google" can be offered on this platform.
  bool get googleAvailable;

  /// The current user, or null when signed out.
  Signal<CloudUser?> get user;

  /// Begins listening for sign-in changes.
  Future<void> start();

  Future<String?> signInWithEmail(String email, String password);
  Future<String?> createAccount(String email, String password, {String? displayName});
  Future<String?> sendPasswordReset(String email);
  Future<String?> signInWithGoogle();
  Future<void> signOut();

  /// Deletes the sign-in account itself (call after deleting cloud data).
  Future<String?> deleteAccount();
}

/// Used when cloud features are unavailable: everything stays local.
class OfflineCloudAuth implements CloudAuth {
  @override
  bool get available => false;

  @override
  bool get googleAvailable => false;

  @override
  final Signal<CloudUser?> user = Signal<CloudUser?>(null);

  static const _msg = 'Cloud sync isn\'t available on this device.';

  @override
  Future<void> start() async {}

  @override
  Future<String?> signInWithEmail(String email, String password) async => _msg;

  @override
  Future<String?> createAccount(String email, String password, {String? displayName}) async => _msg;

  @override
  Future<String?> sendPasswordReset(String email) async => _msg;

  @override
  Future<String?> signInWithGoogle() async => _msg;

  @override
  Future<void> signOut() async {}

  @override
  Future<String?> deleteAccount() async => _msg;
}
