import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('launcher intent filter is separate from the deep-link data URI', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    final filters = RegExp(
      r'<intent-filter\b[\s\S]*?</intent-filter>',
    ).allMatches(manifest).map((match) => match.group(0)!).toList();

    expect(filters, isNotEmpty);

    final launcherFilters = filters.where(
      (filter) =>
          filter.contains('android.intent.action.MAIN') &&
          filter.contains('android.intent.category.LAUNCHER'),
    );
    expect(launcherFilters, hasLength(1));
    expect(
      launcherFilters.single.contains('<data'),
      isFalse,
      reason:
          'A launcher filter with a data URI is not matched by the home screen, '
          'so the app icon disappears after a debug run stops.',
    );

    final deepLinkFilters = filters.where(
      (filter) => filter.contains('<data'),
    );
    expect(deepLinkFilters, isNotEmpty);
    for (final filter in deepLinkFilters) {
      expect(filter.contains('android.intent.category.LAUNCHER'), isFalse);
    }
  });
}
