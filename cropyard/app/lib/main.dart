import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/locale/locale_controller.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app still opens without Firebase (useful before `flutterfire configure`);
  // screens that need the backend show a "not connected" message instead.
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  } catch (e) {
    debugPrint('Firebase not configured: $e');
  }

  final locale = await LocaleController.load();
  runApp(CropYardApp(locale: locale, firebaseReady: firebaseReady));
}
