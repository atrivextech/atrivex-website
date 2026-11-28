// PLACEHOLDER — replaced by `flutterfire configure --project <id>` (see README).
// Until then the app runs without a backend.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase is not configured yet. Run `flutterfire configure`.');
}
