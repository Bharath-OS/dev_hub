import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/org_load_failure_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('orgLoadFailureMessage', () {
    test('network failure keeps network copy', () {
      expect(
        orgLoadFailureMessage(NetworkFailure()),
        NetworkFailure().message,
      );
    });

    test('permission maps to session expired copy', () {
      expect(
        orgLoadFailureMessage(PermissionFailure()),
        kOrgLoadUnauthorizedMessage,
      );
    });

    test('rate-limit ValidationFailure maps to rate-limit copy', () {
      expect(
        orgLoadFailureMessage(
          ValidationFailure('Too many requests. Please wait a moment and try again.'),
        ),
        kOrgLoadRateLimitedMessage,
      );
    });

    test('raw Failure dump maps to generic org-load copy', () {
      final mapped = orgLoadFailureMessage(
        Failure('DioException [bad response]: RAW secret stack dump'),
      );
      expect(mapped, kOrgLoadGenericMessage);
      expect(mapped, isNot(contains('RAW')));
      expect(mapped, isNot(contains('DioException')));
    });
  });
}
