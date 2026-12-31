import 'package:dev_hub/features/chat/domain/entity/pull_request_chat_event.dart';
import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';
import 'package:dev_hub/features/chat/domain/task_chat_visibility.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

/// What happened to a task, as shown in the team chat card header.
enum TaskChatAction {
  created('Task created'),
  started('Task started'),
  inProgress('Task in progress'),
  completed('Task completed'),
  reopened('Task reopened'),
  updated('Task updated'),
  pullRequestOpened('Pull request opened'),
  pullRequestApproved('Pull request approved'),
  pullRequestMerged('Pull request merged'),
  pullRequestClosed('Pull request closed');

  final String headline;
  const TaskChatAction(this.headline);
}

/// One run of text in the card's sentence. Names and titles are emphasized.
class TaskChatSegment {
  final String text;
  final bool emphasized;

  const TaskChatSegment(this.text) : emphasized = false;
  const TaskChatSegment.bold(this.text) : emphasized = true;
}

/// Presentation-neutral content for every task event in team chat: creation,
/// manual status changes and pull request activity.
class TaskChatCardModel {
  final TaskChatAction action;
  final List<TaskChatSegment> sentence;
  final int? prNumber;
  final String? prUrl;

  const TaskChatCardModel({
    required this.action,
    required this.sentence,
    this.prNumber,
    this.prUrl,
  });

  String get headline => action.headline;
  String get plainText => sentence.map((s) => s.text).join();
  String get prLabel => prNumber == null ? 'View PR' : 'View PR #$prNumber';

  factory TaskChatCardModel.created({
    required String actor,
    String? taskTitle,
    List<String> assignees = const [],
  }) {
    final s = _Sentence()
      ..actorDid(actor, 'created')
      ..task(_clean(taskTitle));
    if (assignees.isNotEmpty) {
      s.text(' and assigned it to ');
      for (var i = 0; i < assignees.length; i++) {
        if (i > 0) s.text(i == assignees.length - 1 ? ' and ' : ', ');
        s.bold(assignees[i]);
      }
    }
    return TaskChatCardModel(
      action: TaskChatAction.created,
      sentence: s.done(),
    );
  }

  /// [liveTask] fills in a missing title on older messages.
  factory TaskChatCardModel.statusChanged({
    required String actor,
    required String text,
    String? taskTitle,
    TaskStatusChatDetails? details,
    TasksEntity? liveTask,
  }) {
    final title = _clean(taskTitle);
    final change = TaskChatVisibility.statusChange(
      details: details,
      text: text,
      taskTitle: title,
    );
    final name = title ?? _clean(liveTask?.title);
    final action = _actionFor(change);
    final s = _Sentence();

    switch (action) {
      case TaskChatAction.started:
        s
          ..actorDid(actor, 'started')
          ..task(name);
      case TaskChatAction.inProgress:
        s
          ..actorDid(actor, 'moved')
          ..task(name)
          ..text(' to In Progress');
      case TaskChatAction.completed:
        s
          ..actorDid(actor, 'completed')
          ..task(name);
      case TaskChatAction.reopened:
        s
          ..actorDid(actor, 'reopened')
          ..task(name);
      case TaskChatAction.created ||
          TaskChatAction.updated ||
          TaskChatAction.pullRequestOpened ||
          TaskChatAction.pullRequestApproved ||
          TaskChatAction.pullRequestMerged ||
          TaskChatAction.pullRequestClosed:
        s
          ..actorDid(actor, 'updated')
          ..task(name);
    }

    return TaskChatCardModel(action: action, sentence: s.done());
  }

  /// Pull request activity for the linked task.
  factory TaskChatCardModel.pullRequest({
    String? event,
    String? actor,
    String? taskTitle,
    String? prTitle,
    int? prNumber,
    String? prUrl,
    TasksEntity? liveTask,
  }) {
    final kind = PullRequestChatEvent.fromWire(event);
    final name =
        _clean(taskTitle) ?? _clean(liveTask?.title) ?? _clean(prTitle);
    final livePr = liveTask?.linkedPr;
    var who = _clean(actor);
    // Older messages stored no actor. The author is known for an opened PR.
    if (who == null &&
        kind == PullRequestChatEvent.opened &&
        livePr != null &&
        livePr.number == prNumber) {
      who = _clean(livePr.authorLogin);
    }

    final action = switch (kind) {
      PullRequestChatEvent.opened => TaskChatAction.pullRequestOpened,
      PullRequestChatEvent.approved => TaskChatAction.pullRequestApproved,
      PullRequestChatEvent.merged => TaskChatAction.pullRequestMerged,
      PullRequestChatEvent.closed => TaskChatAction.pullRequestClosed,
      PullRequestChatEvent.unknown => TaskChatAction.updated,
    };

    final s = _Sentence();
    switch (kind) {
      case PullRequestChatEvent.opened when who != null:
        s
          ..bold(who)
          ..text(' opened a pull request for ')
          ..task(name);
      case PullRequestChatEvent.opened:
        s
          ..text('A pull request was opened for ')
          ..task(name);
      case PullRequestChatEvent.approved when who != null:
        s
          ..bold(who)
          ..text(' approved the pull request for ')
          ..task(name);
      case PullRequestChatEvent.approved:
        s
          ..text('The pull request for ')
          ..task(name)
          ..text(' was approved');
      case PullRequestChatEvent.merged when who != null:
        s
          ..bold(who)
          ..text(' merged the pull request for ')
          ..task(name);
      case PullRequestChatEvent.merged:
        s
          ..text('The pull request for ')
          ..task(name)
          ..text(' was merged');
      case PullRequestChatEvent.closed when who != null:
        s
          ..bold(who)
          ..text(' closed the pull request for ')
          ..task(name)
          ..text(' without merging');
      case PullRequestChatEvent.closed:
        s
          ..text('The pull request for ')
          ..task(name)
          ..text(' was closed without merging');
      case PullRequestChatEvent.unknown:
        s
          ..text('The pull request for ')
          ..task(name)
          ..text(' was updated');
    }

    return TaskChatCardModel(
      action: action,
      sentence: s.done(),
      prNumber: prNumber,
      prUrl: _clean(prUrl),
    );
  }

  static TaskChatAction _actionFor(TaskChatStatusChange? change) {
    if (change == null) return TaskChatAction.updated;
    if (change.from != null &&
        TaskStatusWorkflow.isFinished(change.from!) &&
        !TaskStatusWorkflow.isFinished(change.to)) {
      return TaskChatAction.reopened;
    }
    return switch (change.to) {
      TaskStatus.started => TaskChatAction.started,
      TaskStatus.inProgress => TaskChatAction.inProgress,
      TaskStatus.completed || TaskStatus.closed => TaskChatAction.completed,
      TaskStatus.created => TaskChatAction.updated,
    };
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _Sentence {
  final _parts = <TaskChatSegment>[];

  void text(String value) => _parts.add(TaskChatSegment(value));
  void bold(String value) => _parts.add(TaskChatSegment.bold(value));

  void actorDid(String actor, String verb) {
    bold(actor.trim().isEmpty ? 'Someone' : actor.trim());
    text(' $verb ');
  }

  void task(String? title, {bool leading = false}) {
    if (title == null) {
      text(leading ? 'A task' : 'a task');
      return;
    }
    text(leading ? 'The task ' : 'the task ');
    bold(title);
  }

  List<TaskChatSegment> done() => [..._parts, const TaskChatSegment('.')];
}
