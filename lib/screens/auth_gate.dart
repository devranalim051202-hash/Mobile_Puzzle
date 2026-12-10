import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';
import '../services/progress.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthScope extends InheritedWidget {
  const AuthScope({super.key, required this.auth, required super.child});

  final AuthService auth;

  static AuthService of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()!.auth;

  @override
  bool updateShouldNotify(AuthScope oldWidget) => auth != oldWidget.auth;
}

/// Kullanıcıya ait ilerleme deposunu üretir (ör. Firestore).
typedef ProgressFor = ProgressRepository Function(AppUser user);

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, this.progressFor});

  final AuthService auth;

  /// Verilmezse ilerleme telefonda kalır (testler).
  final ProgressFor? progressFor;

  static String? _activeUid;

  /// İlerleme deposunu oturumdaki kullanıcıya bağlar.
  void _bindProgress(AppUser? user) {
    final factory = progressFor;
    if (factory == null || user?.uid == _activeUid) return;
    _activeUid = user?.uid;
    ProgressStore.repository = user == null
        ? LocalProgressRepository()
        : factory(user);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
    stream: auth.changes,
    initialData: auth.currentUser,
    builder: (context, snapshot) {
      final user = snapshot.data;
      _bindProgress(user);
      return user == null ? LoginScreen(auth: auth) : const HomeScreen();
    },
  );
}
