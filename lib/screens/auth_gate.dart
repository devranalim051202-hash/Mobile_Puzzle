import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';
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

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth});

  final AuthService auth;

  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
    stream: auth.changes,
    initialData: auth.currentUser,
    builder: (context, snapshot) =>
        snapshot.data == null ? LoginScreen(auth: auth) : const HomeScreen(),
  );
}
