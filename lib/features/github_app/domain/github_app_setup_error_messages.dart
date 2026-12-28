import 'package:flutter/foundation.dart';

/// Short codes placed in the setup-callback `error` query param (server).
const kGitHubAppSetupErrorMissingInstallation = 'missing_installation';
const kGitHubAppSetupErrorSetupFailed = 'setup_failed';
const kGitHubAppSetupErrorInvalidState = 'invalid_state';

const kGitHubAppSetupGenericMessage =
    'Could not finish GitHub App setup. Please try again.';

const kGitHubAppSetupMissingInstallationMessage =
    'GitHub did not return an installation. Tap Connect again, or ask an admin to approve the app.';

const kGitHubAppSetupInvalidStateMessage =
    'This setup link expired or is invalid. Tap Connect again.';

/// Maps a setup-callback `error` query code to curated UI copy.
/// Unknown / raw exception text → generic; details go to the debug log.
String mapGitHubAppSetupErrorCode(String? code) {
  final trimmed = code?.trim() ?? '';
  if (trimmed.isEmpty) return '';

  switch (trimmed) {
    case kGitHubAppSetupErrorMissingInstallation:
      return kGitHubAppSetupMissingInstallationMessage;
    case kGitHubAppSetupErrorSetupFailed:
      return kGitHubAppSetupGenericMessage;
    case kGitHubAppSetupErrorInvalidState:
      return kGitHubAppSetupInvalidStateMessage;
    default:
      // Legacy redirects may still contain raw exception text.
      debugPrint(
        'Unmapped GitHub App setup error param (hidden from user): $trimmed',
      );
      return kGitHubAppSetupGenericMessage;
  }
}
