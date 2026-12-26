import 'package:flutter/services.dart';

Future<void> configureAppChrome() {
  return SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}
