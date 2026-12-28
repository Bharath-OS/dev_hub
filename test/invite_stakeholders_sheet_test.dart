import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';
import 'package:dev_hub/features/stakeholders/domain/repository/stakeholder_repository.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/invite_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/reinvite_stakeholder_usecase.dart';
import 'package:dev_hub/features/stakeholders/domain/usecases/watch_stakeholders_usecase.dart';
import 'package:dev_hub/features/stakeholders/presentation/providers/stakeholders_providers.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/invite_stakeholders_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingRepo implements StakeholderRepository {
  _RecordingRepo({this.existing = const []});

  final List<StakeholderEntity> existing;
  final List<List<String>> invites = [];

  @override
  Future<void> inviteStakeholders({
    required String workspaceId,
    required String workspaceName,
    required String invitedByUid,
    String invitedByDisplayName = '',
    required List<String> emails,
  }) async {
    invites.add(List.of(emails));
  }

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
  }) => Stream.value(existing);
}

StakeholderEntity _existing(String email) => StakeholderEntity(
  id: 'stk-$email',
  email: email,
  status: StakeholderStatus.pending,
  inviteToken: 'tok',
  workspaceName: 'Demo',
  invitedBy: 'uid',
  invitedAt: DateTime.utc(2026, 1, 1),
  lastNotifiedAt: DateTime.utc(2026, 1, 1),
);

Future<void> _pumpSheet(
  WidgetTester tester, {
  required _RecordingRepo repo,
  String? inviterEmail,
}) async {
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
      child: MaterialApp(
        home: Scaffold(
          body: InviteStakeholdersSheet(
            workspaceId: 'ws',
            workspaceName: 'Demo',
            invitedByUid: 'uid',
            inviterEmail: inviterEmail,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('InviteStakeholdersSheet builds email chips after commit', (
    tester,
  ) async {
    final repo = _RecordingRepo();
    await _pumpSheet(tester, repo: repo);

    await tester.enterText(
      find.byType(TextField),
      'one@example.com two@example.com',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(find.byKey(const Key('chip-one@example.com')), findsOneWidget);
    expect(find.byKey(const Key('chip-two@example.com')), findsOneWidget);
  });

  testWidgets('invalid email shows inline errorText and keeps sheet open', (
    tester,
  ) async {
    final repo = _RecordingRepo();
    await _pumpSheet(tester, repo: repo);

    await tester.enterText(find.byType(TextField), 'bad-email');
    await tester.tap(find.text('Send invites'));
    await tester.pump();

    expect(find.textContaining('Invalid email'), findsOneWidget);
    expect(find.text('Invite stakeholders'), findsOneWidget);
    expect(repo.invites, isEmpty);
  });

  testWidgets('duplicate email shows inline Already invited', (tester) async {
    final repo = _RecordingRepo(existing: [_existing('taken@example.com')]);
    await _pumpSheet(tester, repo: repo);

    await tester.enterText(find.byType(TextField), 'taken@example.com');
    await tester.tap(find.text('Send invites'));
    await tester.pumpAndSettle();

    expect(find.text('Already invited'), findsOneWidget);
    expect(find.text('Invite stakeholders'), findsOneWidget);
    expect(repo.invites, isEmpty);
  });
}
