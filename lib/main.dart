import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'services/audio.dart';
import 'services/auth.dart';
import 'services/firestore_progress.dart';
import 'services/firestore_personal_puzzles.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppAudio.instance.init();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    runApp(SetupErrorApp(message: '$e'));
    return;
  }
  runApp(
    MyApp(
      auth: FirebaseAuthService(),
      progressFor: (user) => FirestoreProgressRepository(user.uid),
      personalFor: (user) => FirestorePersonalPuzzleRepository(user.uid),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.auth,
    this.progressFor,
    this.personalFor,
  });

  /// Giriş servisi. Testlerde sahte bir servis verilir.
  final AuthService auth;

  /// Oturum açan kullanıcının ilerleme deposu; verilmezse telefonda kalır.
  final ProgressFor? progressFor;

  /// Oturum açan kullanıcının kişisel yapboz deposu; verilmezse telefonda kalır.
  final PersonalPuzzlesFor? personalFor;

  @override
  Widget build(BuildContext context) => AuthScope(
    auth: auth,
    child: MaterialApp(
      title: 'Yapboz',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: AuthGate(
        auth: auth,
        progressFor: progressFor,
        personalFor: personalFor,
      ),
    ),
  );
}

/// Firebase başlatılamazsa (ör. henüz yapılandırılmadıysa) gösterilir.
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Uygulama başlatılamadı.\n\n$message',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
