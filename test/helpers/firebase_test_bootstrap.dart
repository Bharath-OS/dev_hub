import 'package:dev_hub/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
// Transitive via firebase_core; used for channel mocks in widget tests.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> ensureFirebaseForTests() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  if (Firebase.apps.isNotEmpty) return;
  try {
    late final FirebaseOptions options;
    try {
      options = DefaultFirebaseOptions.currentPlatform;
    } on UnsupportedError {
      // Desktop Linux CI has no FlutterFire options; mocks + android config
      // are enough for widget/integration harnesses that only need an app.
      options = DefaultFirebaseOptions.android;
    }
    await Firebase.initializeApp(options: options);
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }
}
