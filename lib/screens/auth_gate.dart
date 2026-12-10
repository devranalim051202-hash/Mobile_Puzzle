import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';
import '../services/personal_puzzles.dart';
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

/// Kullanıcıya ait kişisel yapboz deposunu üretir (ör. Firestore).
typedef PersonalPuzzlesFor = PersonalPuzzleRepository Function(AppUser user);

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.auth,
    this.progressFor,
    this.personalFor,
  });

  final AuthService auth;

  /// Verilmezse ilerleme telefonda kalır (testler).
  final ProgressFor? progressFor;

  /// Verilmezse kişisel yapboz kayıtları telefonda kalır (testler).
  final PersonalPuzzlesFor? personalFor;

  static String? _activeUid;

  /// İlerleme ve kişisel yapboz depolarını oturumdaki kullanıcıya bağlar.
  void _bindProgress(AppUser? user) {
    if (progressFor == null && personalFor == null) return;
    if (user?.uid == _activeUid) return;
    _activeUid = user?.uid;
    final progress = progressFor;
    if (progress != null) {
      ProgressStore.repository = user == null
          ? LocalProgressRepository()
          : progress(user);
    }
    final personal = personalFor;
    if (personal != null) {
      PersonalPuzzleStore.repository = user == null
          ? LocalPersonalPuzzleRepository()
          : personal(user);
    }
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
