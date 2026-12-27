import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards against presentation widgets rendering raw exception dumps.
///
/// Skips `lib/features/calls/**` (owned by a separate PR).
void main() {
  test('presentation code does not render e.toString() / raw \$e dumps', () {
    final roots = [
      Directory('lib/features'),
      Directory('lib/shared/presentation'),
    ];
    final presentationPath = RegExp(
      r'/(presentation|pages|screens|widgets)/',
    );
    final skipCalls = RegExp(r'/features/calls/');

    // Patterns that put the raw exception object into user-visible UI.
    final banned = <RegExp>[
      // Text(e.toString()) / Text(error.toString())
      RegExp(r'Text\s*\(\s*(?:error|e)\.toString\(\)'),
      // Multi-line: sole argument line inside a Text(...)
      RegExp(r'^\s*(?:error|e)\.toString\(\),?\s*$'),
      // Text('... $e') / Could not load X: $e
      RegExp(r"Text\s*\(\s*'[^']*\$e"),
      RegExp(r'Text\s*\(\s*"[^"]*\$e'),
      RegExp(r'Could not .*: \$e'),
      // AsyncValue / error builders: message: error.toString()
      RegExp(r'message:\s*(?:error|e)\.toString\(\)'),
      // Wrapping raw dumps in ValidationFailure makes them trusted and shown.
      RegExp(r'ValidationFailure\s*\(\s*(?:error|e)\.toString\(\)'),
      RegExp(r"""ValidationFailure\s*\(\s*'\$e'\s*\)"""),
      RegExp(r'''ValidationFailure\s*\(\s*"\$e"\s*\)'''),
      RegExp(r"""ValidationFailure\s*\(\s*'[^']*\$e[^']*'\s*\)"""),
      RegExp(r'''ValidationFailure\s*\(\s*"[^"]*\$e[^"]*"\s*\)'''),
    ];

    final violations = <String>[];

    for (final root in roots) {
      if (!root.existsSync()) continue;
      for (final entity in root.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final path = entity.path.replaceAll('\\', '/');
        if (skipCalls.hasMatch(path)) continue;
        if (!presentationPath.hasMatch(path)) continue;

        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          final trimmed = line.trimLeft();
          if (trimmed.startsWith('//') || trimmed.startsWith('*')) continue;
          if (trimmed.contains('debugPrint') || trimmed.contains('log(')) {
            continue;
          }
          for (final pattern in banned) {
            if (pattern.hasMatch(line)) {
              violations.add('$path:${i + 1}: ${line.trim()}');
              break;
            }
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Presentation must use failureMessage/showAppError, not raw dumps:\n'
          '${violations.join('\n')}',
    );
  });
}
