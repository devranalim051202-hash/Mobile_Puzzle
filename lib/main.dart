import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/audio.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppAudio.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Yapboz',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: const HomeScreen(),
  );
}
