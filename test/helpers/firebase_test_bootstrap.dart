import 'package:dev_hub/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
// Transitive via firebase_core; used for channel mocks in widget tests.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';

FirebaseOptions _optionsForTests() {
  try {
    return DefaultFirebaseOptions.currentPlatform;
  } on UnsupportedError {
    // FlutterFire has no linux entry; desktop integration_test uses android opts.
    return DefaultFirebaseOptions.android;
  }
}

Future<void> ensureFirebaseForTests() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  if (Firebase.apps.isNotEmpty) return;
  try {
    await Firebase.initializeApp(options: _optionsForTests());
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }
}
