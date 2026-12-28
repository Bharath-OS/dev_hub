import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/workspace/data/list_org_repositories_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('listOrgRepositoriesFailure', () {
    test('allowlists known install guidance', () {
      final failure = listOrgRepositoriesFailure(
        FirebaseFunctionsException(
          code: 'failed-precondition',
          message: kListOrgMissingAppMessage,
        ),
      );
      expect(failure, isA<ValidationFailure>());
      expect(failure.message, kListOrgMissingAppMessage);
    });

    test('maps unauthenticated without trusting raw text', () {
      final failure = listOrgRepositoriesFailure(
        FirebaseFunctionsException(
          code: 'unauthenticated',
          message: 'RAW dump should not surface',
        ),
      );
      expect(failure.message, kListOrgSignInMessage);
      expect(failure.message, isNot(contains('RAW')));
    });

    test('unknown message falls back to generic', () {
      final failure = listOrgRepositoriesFailure(
        FirebaseFunctionsException(
          code: 'internal',
          message: 'stack [secret]',
        ),
      );
      expect(failure.message, kListOrgGenericMessage);
      expect(failure.message, isNot(contains('secret')));
    });
  });
}
