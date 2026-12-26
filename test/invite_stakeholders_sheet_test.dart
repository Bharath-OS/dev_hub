import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _NoOpStakeholderRepository implements StakeholderRepository {
  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {}

  @override
  Future<void> reinviteStakeholder({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> resendStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Future<void> revokeStakeholderInvite({
    required String workspaceId,
    required String stakeholderId,
  }) async {}

  @override
  Stream<List<StakeholderEntity>> watchStakeholders({
    required String workspaceId,
  }) => Stream.value(const []);
}

void main() {
  testWidgets('InviteStakeholdersSheet builds email chips after commit', (
    tester,
  ) async {
    final repo = _NoOpStakeholderRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inviteStakeholdersUseCaseProvider.overrideWithValue(
            InviteStakeholdersUseCase(repo),
          ),
          watchStakeholdersUseCaseProvider.overrideWithValue(
            WatchStakeholdersUseCase(repo),
          ),
          reinviteStakeholderUseCaseProvider.overrideWithValue(
            ReinviteStakeholderUseCase(repo),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: InviteStakeholdersSheet(
              workspaceId: 'ws',
              workspaceName: 'Demo',
              invitedByUid: 'uid',
            ),
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'one@example.com two@example.com',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(find.byKey(const Key('chip-one@example.com')), findsOneWidget);
    expect(find.byKey(const Key('chip-two@example.com')), findsOneWidget);
  });
}
