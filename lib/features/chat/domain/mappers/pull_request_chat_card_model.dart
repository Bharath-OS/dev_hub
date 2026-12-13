import 'package:dev_hub/features/chat/domain/entity/message_entity.dart';
import 'package:dev_hub/features/chat/domain/entity/pull_request_chat_event.dart';

/// Presentation-neutral PR card view data (domain → UI).
class PullRequestChatCardModel {
  final PullRequestChatEvent event;
  final String headline;
  final String prTitle;
  final String taskLabel;
  final String? prUrl;
  final int? prNumber;

  const PullRequestChatCardModel({
    required this.event,
    required this.headline,
    required this.prTitle,
    required this.taskLabel,
    this.prUrl,
    this.prNumber,
  });

  factory PullRequestChatCardModel.fromMessage(MessageEntity message) {
    final event = PullRequestChatEvent.fromWire(message.prEvent);
    final prTitle = (message.prTitle ?? '').trim().isEmpty
        ? 'Pull request'
        : message.prTitle!.trim();
    final taskId = message.taskId ?? '';
    final taskTitle = (message.taskTitle ?? '').trim();
    final taskLabel = taskId.isEmpty
        ? (taskTitle.isEmpty ? 'Linked task' : taskTitle)
        : taskTitle.isEmpty
            ? 'Task #$taskId'
            : 'Task #$taskId · $taskTitle';

    final headline = switch (event) {
      PullRequestChatEvent.opened => 'Pull request opened',
      PullRequestChatEvent.merged => 'Pull request merged',
      PullRequestChatEvent.closed => 'Pull request closed',
      PullRequestChatEvent.approved => 'Pull request approved',
      PullRequestChatEvent.unknown => 'Pull request update',
    };

    return PullRequestChatCardModel(
      event: event,
      headline: headline,
      prTitle: prTitle,
      taskLabel: taskLabel,
      prUrl: message.prUrl,
      prNumber: message.prNumber,
    );
  }
}