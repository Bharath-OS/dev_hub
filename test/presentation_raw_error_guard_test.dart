import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Structural guard: UI-bound copy must come from curated mappers.
///
/// Scans **all** of `lib/` (not just presentation/bloc). Skips
/// `lib/features/calls/**` (owned by a separate PR) and known mapper /
/// failure-definition files.
///
/// Flags:
/// - AuthFailure(state.message)-style trusted wrapping
/// - FirebaseFunctionsException.message / e.message / PaymentFailureResponse.message
///   reaching a Failure / left(...) without a mapper
/// - URL error params rendered via Text without a mapper
void main() {
  test('lib/ never surfaces raw external errors without a curated mapper', () {
    final root = Directory('lib');
    final skipCalls = RegExp(r'/features/calls/');
    final skipMapperFiles = RegExp(
      r'(failure_messages|dio_failure_mapper|org_load_failure_messages|'
      r'github_auth_failure_messages|github_app_setup_error_messages|'
      r'github_app_callable_errors|payments_error_messages|'
      r'payments_messages|list_org_repositories_messages|'
      r'stakeholder_mutation_errors|failures)\.dart$',
    );

    final bannedLine = <RegExp>[
      // Raw exception object into Text / snackbar message.
      RegExp(r'Text\s*\(\s*(?:error|e)\.toString\(\)'),
      RegExp(r"Text\s*\(\s*'[^']*\$e"),
      RegExp(r'Text\s*\(\s*"[^"]*\$e'),
      RegExp(r'Could not .*: \$e'),
      // Failure('… $e') / Failure("… $e") — raw exception interpolation.
      RegExp(r"Failure\s*\(\s*'[^']*\$e[^']*'\s*\)"),
      RegExp(r'Failure\s*\(\s*"[^"]*\$e[^"]*"\s*\)'),
      RegExp(r'message:\s*(?:error|e)\.toString\(\)'),
      // Trusted wrapping of state / raw dumps into Auth/Validation failures.
      RegExp(r'AuthFailure\s*\(\s*state\.message'),
      RegExp(r'ValidationFailure\s*\(\s*state\.(?:error|message)!?\s*\)'),
      RegExp(r'(?:Auth|Validation)Failure\s*\(\s*(?:error|e)\.toString\(\)'),
      RegExp(r"(?:Auth|Validation)Failure\s*\(\s*'\$e'\s*\)"),
      RegExp(r'(?:Auth|Validation)Failure\s*\(\s*"\$e"\s*\)'),
      RegExp(r"(?:Auth|Validation)Failure\s*\(\s*'[^']*\$e[^']*'\s*\)"),
      RegExp(r'(?:Auth|Validation)Failure\s*\(\s*"[^"]*\$e[^"]*"\s*\)'),
      // External .message into trusted Failure / Either left without mapper.
      RegExp(r'(?:Auth|Validation)Failure\s*\(\s*(?:e|error)\.message\s*\)'),
      RegExp(r'left\s*\(\s*(?:e|error)\.message\s*\)'),
      RegExp(r'return\s+left\s*\(\s*(?:e|error)\.message\s*\)'),
      // Razorpay PaymentFailureResponse.message passed straight through.
      RegExp(r'message:\s*response\.message\b'),
      // URL / route error param rendered as Text without a mapper.
      RegExp(r'Text\s*\(\s*(?:widget\.)?errorMessage\b'),
      RegExp(r'Text\s*\(\s*state\.uri\.queryParameters\s*\['),
    ];

    final bannedMultiline = <RegExp>[
      RegExp(
        r'FirebaseFunctionsException[\s\S]{0,240}?'
        r'(?:Failure\s*\(\s*(?:e|error)\.message|left\s*\(\s*(?:e|error)\.message|'
        r'(?:Auth|Validation)Failure\s*\(\s*(?:e|error)\.message)',
        multiLine: true,
      ),
      RegExp(
        r'PaymentFailureResponse[\s\S]{0,200}?'
        r'(?:message:\s*response\.message|Failure\s*\(\s*response\.message)',
        multiLine: true,
      ),
      RegExp(
        r'queryParameters\s*\[[\s\S]{0,40}?error[\s\S]{0,400}?'
        r'Text\s*\(\s*(?:widget\.)?errorMessage',
        multiLine: true,
      ),
      RegExp(r'AuthFailure\s*\(\s*state\.message', multiLine: true),
      RegExp(
        r'showAppError\s*\(\s*context\s*,\s*AuthFailure\s*\(\s*state\.message',
        multiLine: true,
      ),
    ];

    final violations = <String>[];

    for (final entity in root.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (skipCalls.hasMatch(path)) continue;
      if (skipMapperFiles.hasMatch(path)) continue;

      final source = entity.readAsStringSync();
      final lines = const LineSplitter().convert(source);

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//') || trimmed.startsWith('*')) continue;
        if (trimmed.contains('debugPrint') || trimmed.contains('log(')) {
          continue;
        }
        if (trimmed.contains('mapCheckoutFunctionsError') ||
            trimmed.contains('mapVerifyFunctionsError') ||
            trimmed.contains('mapRazorpayGatewayError') ||
            trimmed.contains('mapGitHubAppSetupErrorCode') ||
            trimmed.contains('mapGitHubAppCallableError') ||
            trimmed.contains('mapDioException') ||
            trimmed.contains('orgLoadFailureMessage') ||
            trimmed.contains('githubAuthFailureMessage') ||
            trimmed.contains('authLogoutFailureMessage') ||
            trimmed.contains('failureMessage(') ||
            trimmed.contains('friendlyStakeholder')) {
          continue;
        }
        for (final pattern in bannedLine) {
          if (pattern.hasMatch(line)) {
            violations.add('$path:${i + 1}: ${line.trim()}');
            break;
          }
        }
      }

      final collapsed = source.replaceAll(RegExp(r'//.*'), '');
      for (final pattern in bannedMultiline) {
        final match = pattern.firstMatch(collapsed);
        if (match == null) continue;
        final window = match.group(0) ?? '';
        if (window.contains('mapCheckoutFunctionsError') ||
            window.contains('mapVerifyFunctionsError') ||
            window.contains('mapRazorpayGatewayError') ||
            window.contains('mapGitHubAppCallableError') ||
            window.contains('mapGitHubAppSetupErrorCode') ||
            window.contains('orgLoadFailureMessage') ||
            window.contains('githubAuthFailureMessage') ||
            window.contains('mapGitHubAppError') ||
            window.contains('listOrgRepositoriesFailure')) {
          continue;
        }
        violations.add('$path: multiline match for ${pattern.pattern}');
      }
    }

    final unique = violations.toSet().toList()..sort();
    expect(
      unique,
      isEmpty,
      reason:
          'Must use failureMessage / curated mappers; never show Dio/CF/'
          'Razorpay/URL/exception dumps:\n${unique.join('\n')}',
    );
  });
}
