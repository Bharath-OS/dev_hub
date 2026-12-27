import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards against low-contrast success snackbars (`AppColors.success` ≈ 2.54:1
/// with white). Success toasts must use [AppColors.snackbarSuccess] via
/// [CustomSnackBar.showSuccess] / `showSuccessSnackBar`.
void main() {
  test('lib must not use AppColors.success as a SnackBar background', () {
    final lib = Directory('lib');
    expect(lib.existsSync(), isTrue);

    final offenders = <String>[];
    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//')) continue;

        final isSnackBarBg =
            line.contains('backgroundColor:') &&
            line.contains('AppColors.success');
        final isCustomSnackColor =
            (line.contains('color:') || line.contains('? AppColors.success')) &&
            line.contains('AppColors.success') &&
            _looksLikeSnackBarCall(lines, i);

        if (isSnackBarBg || isCustomSnackColor) {
          offenders.add('${file.path}:${i + 1}: ${line.trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'Use CustomSnackBar.showSuccess / AppColors.snackbarSuccess instead:\n'
          '${offenders.join('\n')}',
    );
  });
}

bool _looksLikeSnackBarCall(List<String> lines, int index) {
  // Look upward a few lines for CustomSnackBar.show / showSnackBar context.
  final start = index > 12 ? index - 12 : 0;
  final window = lines.sublist(start, index + 1).join('\n');
  return window.contains('CustomSnackBar.show') ||
      window.contains('showSnackBar') ||
      window.contains('SnackBar(');
}
