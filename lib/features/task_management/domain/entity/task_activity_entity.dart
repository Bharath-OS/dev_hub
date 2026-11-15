enum TaskActivityType {
  created,
  updated,
  statusChanged,
  completed,
  deleted,
  prOpened,
  prMerged,
  prClosed,
  prApproved,
  assigneeChanged,
}

class TaskActivityEntity {
  final String id;
  final TaskActivityType type;
  final String message;
  final String actorLogin;
  final String? actorUid;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  const TaskActivityEntity({
    required this.id,
    required this.type,
    required this.message,
    required this.actorLogin,
    required this.createdAt,
    this.actorUid,
    this.metadata = const {},
  });
}
