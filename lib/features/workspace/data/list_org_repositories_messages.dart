import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:flutter/foundation.dart';

/// Curated callable copy for `list_org_app_repositories` (must stay in sync
/// with `functions/github_app/issue_ops.py` / callables).
const kListOrgMissingAppMessage =
    'Install the Dev Hub GitHub App on this organization, then refresh the repository list.';

const kListOrgExpiredAppMessage =
    'The GitHub App installation is missing or expired. '
    'Tap Refresh status on the workspace, then try again.';

const kListOrgChooseOrgMessage = 'Choose an organization first.';

const kListOrgSignInMessage = 'Sign in to list repositories.';

const kListOrgGenericMessage =
    'Could not load repositories. Please try again.';

const kKnownListOrgRepoMessages = <String>{
  kListOrgMissingAppMessage,
  kListOrgExpiredAppMessage,
  kListOrgChooseOrgMessage,
  kListOrgSignInMessage,
  'Could not list repositories.',
};

/// Maps a callable failure to a trusted [ValidationFailure] with allowlisted
/// product copy only — never trusts arbitrary Cloud Functions text.
ValidationFailure listOrgRepositoriesFailure(FirebaseFunctionsException error) {
  final message = error.message?.trim();
  if (message != null && kKnownListOrgRepoMessages.contains(message)) {
    return ValidationFailure(message);
  }

  switch (error.code) {
    case 'unauthenticated':
      return ValidationFailure(kListOrgSignInMessage);
    case 'failed-precondition':
      return ValidationFailure(kListOrgMissingAppMessage);
    case 'invalid-argument':
      return ValidationFailure(kListOrgChooseOrgMessage);
    default:
      break;
  }

  debugPrint(
    'Unmapped list_org_app_repositories error (hidden from user): '
    '${error.code} ${error.message}',
  );
  return ValidationFailure(kListOrgGenericMessage);
}
