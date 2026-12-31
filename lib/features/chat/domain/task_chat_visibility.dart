import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

/// Which task status changes belong in team chat.
///
/// Completion and reopen always show. A task with no GitHub issue also shows
/// its first move from Created into Started or In Progress. Every other status
/// change stays on the task Activity list.
class TaskChatVisibility {
  TaskChatVisibility._();

  static bool showsStatusChange({
    required TaskStatus? from,
    required TaskStatus to,
    required bool? linkedToGitHub,
  }) {
    if (TaskStatusWorkflow.isFinished(to)) return true;
    if (from != null &&
        TaskStatusWorkflow.isFinished(from) &&
        !TaskStatusWorkflow.isFinished(to)) {
      return true;
    }
    if (linkedToGitHub != false || from != TaskStatus.created) return false;
    return to == TaskStatus.started || to == TaskStatus.inProgress;
  }

  static bool showsMessage(
    MessageEntity message, {
    required bool? linkedToGitHub,
  }) {
    if (message.type != 'taskStatusChanged') return true;
    final change = statusChange(
      details: message.taskStatus,
      text: message.text,
      taskTitle: message.taskTitle,
    );
    if (change == null) return false;
    // Older "marked in progress" sentences did not store the previous status.
    // A workspace-only task still needs that first progress card.
    if (change.from == null &&
        change.to == TaskStatus.inProgress &&
        linkedToGitHub == false) {
      return true;
    }
    return showsStatusChange(
      from: change.from,
      to: change.to,
      linkedToGitHub: linkedToGitHub,
    );
  }

  /// Reads the stored status snapshot, or the sentence older clients posted.
  static TaskChatStatusChange? statusChange({
    TaskStatusChatDetails? details,
    required String text,
    String? taskTitle,
  }) {
    if (details?.toStatus != null) {
      return TaskChatStatusChange(
        from: details!.fromStatus == null
            ? null
            : TaskStatusWorkflow.fromFirestoreState(details.fromStatus!),
        to: TaskStatusWorkflow.fromFirestoreState(details.toStatus!),
      );
    }
    return parseLegacy(text, taskTitle ?? '');
  }

  static TaskChatStatusChange? parseLegacy(String text, String title) {
    final body = text.trim();
    final marker = title.trim().isEmpty ? 'a task' : title.trim();
    final index = body.indexOf(' $marker');
    if (index < 0) return null;
    final before = body.substring(0, index);
    final after = body.substring(index + marker.length + 1).trim();

    if (before.endsWith(' reopened')) {
      return const TaskChatStatusChange(
        from: TaskStatus.completed,
        to: TaskStatus.started,
      );
    }
    if (before.endsWith(' completed')) {
      return const TaskChatStatusChange(to: TaskStatus.completed);
    }
    if (before.endsWith(' started')) {
      return const TaskChatStatusChange(
        from: TaskStatus.created,
        to: TaskStatus.started,
      );
    }
    if (before.endsWith(' submitted') && after == 'for review') {
      return const TaskChatStatusChange(to: TaskStatus.inProgress);
    }
    if (before.endsWith(' moved') && after == 'to Created') {
      return const TaskChatStatusChange(to: TaskStatus.created);
    }
    if (before.endsWith(' marked')) {
      if (after == 'in progress') {
        return const TaskChatStatusChange(to: TaskStatus.inProgress);
      }
      if (after == 'started') {
        return const TaskChatStatusChange(
          from: TaskStatus.inProgress,
          to: TaskStatus.started,
        );
      }
    }
    return null;
  }
}

class TaskChatStatusChange {
  final TaskStatus? from;
  final TaskStatus to;

  const TaskChatStatusChange({this.from, required this.to});
}
