import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the app is running on web. Overridable in tests.
final isWebPlatformProvider = Provider<bool>((ref) => kIsWeb);
