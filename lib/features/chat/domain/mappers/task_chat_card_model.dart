import 'package:dev_hub/features/chat/domain/entity/pull_request_chat_event.dart';
import 'package:dev_hub/features/chat/domain/entity/task_status_chat_details.dart';
import 'package:dev_hub/features/task_management/domain/entity/tasks_entity.dart';
import 'package:dev_hub/features/task_management/domain/task_status_workflow.dart';

/// What happened to a task, as shown in the team chat card header.
enum TaskChatAction {
  created('Task created'),
  started('Task started'),
  inProgress('Task in progress'),
  completed('Task completed'),
  reopened('Task reopened'),
  movedToCreated('Task moved to Created'),
  updated('Task updated');

  final String headline;
  const TaskChatAction(this.headline);

  static TaskChatAction forStatus(TaskStatus? status) => switch (status) {
    TaskStatus.created => movedToCreated,
    TaskStatus.started => started,
    TaskStatus.inProgress => inProgress,
    TaskStatus.completed || TaskStatus.closed => completed,
    null => updated,
  };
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

  /// [liveTask] supplies the pull request for older messages that stored no
  /// status snapshot.
  factory TaskChatCardModel.statusChanged({
    required String actor,
    required String text,
    String? taskTitle,
    TaskStatusChatDetails? details,
    int? prNumber,
    String? prUrl,
    TasksEntity? liveTask,
  }) {
    final title = _clean(taskTitle);
    final change = details?.toStatus != null
        ? _Change(
            from: details!.fromStatus == null
                ? null
                : TaskStatusWorkflow.fromFirestoreState(details.fromStatus!),
            to: TaskStatusWorkflow.fromFirestoreState(details.toStatus!),
          )
        : _parseLegacy(text, title ?? '');

    final s = _Sentence();
    final name = title ?? _clean(liveTask?.title);
    var action = TaskChatAction.forStatus(change?.to);
    if (change != null && change.reopened) action = TaskChatAction.reopened;

    switch (action) {
      case TaskChatAction.started when change?.from == TaskStatus.inProgress:
        s
          ..actorDid(actor, 'moved')
          ..task(name)
          ..text(' back to Started');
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
      case TaskChatAction.movedToCreated:
        s
          ..actorDid(actor, 'moved')
          ..task(name)
          ..text(' back to Created');
      case TaskChatAction.created || TaskChatAction.updated:
        s
          ..actorDid(actor, 'updated')
          ..task(name);
    }

    final livePr = details == null && (liveTask?.hasGitHubIssue ?? false)
        ? liveTask!.linkedPr
        : null;
    return TaskChatCardModel(
      action: action,
      sentence: s.done(),
      prNumber: prNumber ?? livePr?.number,
      prUrl: _clean(prUrl) ?? _clean(livePr?.htmlUrl),
    );
  }

  /// Pull request activity, described by its effect on the linked task.
  factory TaskChatCardModel.pullRequest({
    String? event,
    String? actor,
    String? taskTitle,
    String? prTitle,
    TaskStatusChatDetails? details,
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

    final stored = details?.toStatus == null
        ? null
        : TaskStatusWorkflow.fromFirestoreState(details!.toStatus!);
    final status = switch (kind) {
      PullRequestChatEvent.merged => TaskStatus.completed,
      PullRequestChatEvent.opened ||
      PullRequestChatEvent.closed => TaskStatus.inProgress,
      PullRequestChatEvent.approved => stored ?? TaskStatus.inProgress,
      PullRequestChatEvent.unknown => stored,
    };
    var action = TaskChatAction.forStatus(status);
    if (action == TaskChatAction.movedToCreated) {
      action = TaskChatAction.updated;
    }

    final s = _Sentence();
    switch (kind) {
      case PullRequestChatEvent.opened when who != null:
        s
          ..bold(who)
          ..text(' opened a pull request and moved ')
          ..task(name)
          ..text(' to In Progress');
      case PullRequestChatEvent.opened:
        s
          ..task(name, leading: true)
          ..text(' moved to In Progress when a pull request was opened');
      case PullRequestChatEvent.merged when who != null:
        s
          ..bold(who)
          ..text(' merged the pull request and completed ')
          ..task(name);
      case PullRequestChatEvent.merged:
        s
          ..task(name, leading: true)
          ..text(' was completed when the pull request was merged');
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

  static String? _clean(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Recovers the status from the one-line text older clients posted.
  static _Change? _parseLegacy(String text, String title) {
    final body = text.trim();
    final marker = title.isEmpty ? 'a task' : title;
    final index = body.indexOf(' $marker');
    if (index < 0) return null;
    final before = body.substring(0, index);
    final after = body.substring(index + marker.length + 1).trim();

    if (before.endsWith(' reopened')) {
      return const _Change(from: TaskStatus.completed, to: TaskStatus.started);
    }
    if (before.endsWith(' completed')) {
      return const _Change(to: TaskStatus.completed);
    }
    if (before.endsWith(' started')) {
      return const _Change(to: TaskStatus.started);
    }
    if (before.endsWith(' submitted') && after == 'for review') {
      return const _Change(to: TaskStatus.inProgress);
    }
    if (before.endsWith(' moved') && after == 'to Created') {
      return const _Change(to: TaskStatus.created);
    }
    if (before.endsWith(' marked')) {
      if (after == 'in progress') {
        return const _Change(to: TaskStatus.inProgress);
      }
      if (after == 'started') {
        return const _Change(
          from: TaskStatus.inProgress,
          to: TaskStatus.started,
        );
      }
    }
    return null;
  }
}

class _Change {
  final TaskStatus? from;
  final TaskStatus to;

  const _Change({this.from, required this.to});

  bool get reopened =>
      from != null &&
      TaskStatusWorkflow.isFinished(from!) &&
      !TaskStatusWorkflow.isFinished(to);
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
