import 'package:dev_hub/features/github_app/domain/github_app_setup_error_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapGitHubAppSetupErrorCode', () {
    test('maps missing_installation', () {
      expect(
        mapGitHubAppSetupErrorCode(kGitHubAppSetupErrorMissingInstallation),
        kGitHubAppSetupMissingInstallationMessage,
      );
    });

    test('maps setup_failed', () {
      expect(
        mapGitHubAppSetupErrorCode(kGitHubAppSetupErrorSetupFailed),
        kGitHubAppSetupGenericMessage,
      );
    });

    test('unknown / raw exception text → generic', () {
      final mapped = mapGitHubAppSetupErrorCode(
        'Exception: boom [secret-installation]',
      );
      expect(mapped, kGitHubAppSetupGenericMessage);
      expect(mapped, isNot(contains('secret')));
      expect(mapped, isNot(contains('Exception')));
    });

    test('empty → empty', () {
      expect(mapGitHubAppSetupErrorCode(null), '');
      expect(mapGitHubAppSetupErrorCode(''), '');
    });
  });
}
