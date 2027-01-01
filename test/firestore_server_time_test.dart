import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub/core/utils/firestore_time.dart';
import 'package:dev_hub/features/calls/data/models/team_call_model.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:dev_hub/features/chat/data/models/message_model.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/task_management/data/models/issue_model.dart';
import 'package:dev_hub/features/task_management/data/models/task_activity_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads timestamps, ISO strings, and pending server times', () {
    final instant = DateTime.utc(2026, 3, 4, 5, 6, 7);
    expect(readFirestoreDateTime(Timestamp.fromDate(instant)), instant.toLocal());
    expect(
      readFirestoreDateTime('2026-03-04T05:06:07.000Z')?.toUtc(),
      instant,
    );
    expect(readFirestoreDateTime(null), isNull);
    expect(readFirestoreTimeIso(null), '');
  });

  test('chat writes use a server timestamp and still read older timestamps', () {
    final message = MessageModel(
      id: 'm1',
      workspaceId: 'ws',
      teamId: 'team',
      senderId: 'u1',
      senderName: 'Ada',
      type: 'text',
      text: 'Hello',
      createdAt: DateTime.utc(2027, 1, 1, 12),
      status: 'sent',
    );

    expect(message.toFirestore()['createdAt'], isA<FieldValue>());

    final stored = MessageModel.fromFirestore(
      id: 'm1',
      data: {
        ...message.toFirestore(),
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 6, 1, 8)),
      },
    );
    expect(stored.createdAt.toUtc(), DateTime.utc(2026, 6, 1, 8));
  });

  test('task, milestone, and activity reads accept server timestamps', () {
    final instant = DateTime.utc(2026, 5, 1, 9);
    final stamp = Timestamp.fromDate(instant);

    final issue = IssueModel.fromFirestore({
      'issueId': 't1',
      'title': 'Ship',
      'workspace_id': 'ws',
      'team_id': '1',
      'created_at': stamp,
      'updated_at': stamp,
      'state': 'open',
    });
    expect(issue.toEntity().createdAt.toUtc(), instant);

    final milestone = MilestoneModel.fromFirestore({
      'id': 'ms1',
      'workspaceId': 'ws',
      'title': 'Launch',
      'createdAt': stamp,
      'updatedAt': stamp,
    });
    expect(milestone.createdAt.toUtc(), instant);
    expect(milestone.updatedAt.toUtc(), instant);
    expect(milestone.toFirestore()['createdAt'], isA<FieldValue>());

    final activity = TaskActivityModel.fromFirestore('a1', {
      'type': 'created',
      'message': 'created this task',
      'actorLogin': 'ada',
      'createdAt': stamp,
    });
    expect(activity.toEntity().createdAt.toUtc(), instant);
    expect(activity.toFirestore()['createdAt'], isA<FieldValue>());
  });

  test('call writes use a server timestamp and still read older timestamps', () {
    final call = TeamCallModel(
      id: 'c1',
      workspaceId: 'ws',
      teamId: '1',
      channelName: 'ch',
      callerUid: 'a',
      callerName: 'A',
      calleeUid: 'b',
      calleeName: 'B',
      mediaType: CallMediaType.voice,
      status: TeamCallStatus.ringing,
      createdAt: DateTime.utc(2027, 1, 1),
      answeredAt: DateTime.utc(2027, 1, 1, 0, 1),
    );

    final written = call.toFirestore();
    expect(written['createdAt'], isA<FieldValue>());
    expect(written['answeredAt'], isA<FieldValue>());

    final stored = TeamCallModel.fromFirestore('c1', {
      ...written,
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 6, 1, 8)),
      'answeredAt': Timestamp.fromDate(DateTime.utc(2026, 6, 1, 8, 1)),
    });
    expect(stored.createdAt.toUtc(), DateTime.utc(2026, 6, 1, 8));
    expect(stored.answeredAt?.toUtc(), DateTime.utc(2026, 6, 1, 8, 1));
  });
}
