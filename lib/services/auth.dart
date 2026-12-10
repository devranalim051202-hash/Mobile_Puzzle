import 'package:firebase_auth/firebase_auth.dart';

/// Oturum açmış kullanıcı.
class AppUser {
  const AppUser({required this.uid, required this.email});
  final String uid;
  final String? email;
}

/// Kullanıcıya gösterilecek Türkçe hata.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Kayıt, giriş ve çıkış. Ekranlar yalnızca bu arayüzü bilir;
/// testlerde sahte bir sürümü kullanılır.
abstract class AuthService {
  /// Uygulama açılırken ve oturum her değiştiğinde güncel kullanıcıyı verir.
  Stream<AppUser?> get changes;
  AppUser? get currentUser;

  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  static AppUser? _map(User? user) =>
      user == null ? null : AppUser(uid: user.uid, email: user.email);

  @override
  Stream<AppUser?> get changes => _auth.authStateChanges().map(_map);

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<void> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<void> register(String email, String password) => _run(
    () => _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<void> signOut() => _auth.signOut();

  static Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(messageFor(e.code));
    }
  }

  /// Firebase hata kodlarını kullanıcının anlayacağı mesaja çevirir.
  static String messageFor(String code) => switch (code) {
    'invalid-email' => 'E-posta adresi geçerli değil.',
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'user-not-found' ||
    'wrong-password' => 'E-posta ya da şifre hatalı.',
    'email-already-in-use' => 'Bu e-posta ile zaten bir hesap var.',
    'weak-password' => 'Şifre çok zayıf. En az 6 karakter kullan.',
    'user-disabled' => 'Bu hesap devre dışı bırakılmış.',
    'network-request-failed' =>
      'İnternet bağlantısı yok. Bağlantını kontrol edip tekrar dene.',
    'too-many-requests' => 'Çok fazla deneme yapıldı. Biraz sonra tekrar dene.',
    _ => 'Bir sorun oluştu ($code). Tekrar dene.',
  };
}
