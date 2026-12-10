// GEÇİCİ DOSYA. `flutterfire configure` çalıştırılınca bu dosyanın yerine
// Firebase projesinin gerçek ayarları yazılır.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
    'Firebase henüz yapılandırılmadı. Proje klasöründe '
    '`flutterfire configure` komutunu çalıştır.',
  );
}
