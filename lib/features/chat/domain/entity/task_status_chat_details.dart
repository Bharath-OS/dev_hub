/// Task status change stored on a chat message.
///
/// Statuses use the Firestore task `state` values (`created`, `started`,
/// `in_progress`, `completed`).
class TaskStatusChatDetails {
  final String? fromStatus;
  final String? toStatus;

  const TaskStatusChatDetails({this.fromStatus, this.toStatus});
}
