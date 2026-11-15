import 'package:dev_hub/features/task_management/domain/entity/task_activity_entity.dart';

class TaskActivityModel {
  final String id;
  final String type;
  final String message;
  final String actorLogin;
  final String? actorUid;
  final Map<String, dynamic> metadata;
  final String createdAt;

  const TaskActivityModel({
    required this.id,
    required this.type,
    required this.message,
    required this.actorLogin,
    required this.createdAt,
    this.actorUid,
    this.metadata = const {},
  });

  factory TaskActivityModel.fromFirestore(
    String id,
    Map<String, dynamic> json,
  ) {
    final rawMeta = json['metadata'];
    return TaskActivityModel(
      id: id,
      type: (json['type'] ?? 'updated').toString(),
      message: (json['message'] ?? '').toString(),
      actorLogin: (json['actorLogin'] ?? json['actor_login'] ?? '').toString(),
      actorUid: (json['actorUid'] ?? json['actor_uid'])?.toString(),
      metadata: rawMeta is Map
          ? Map<String, dynamic>.from(rawMeta)
          : const <String, dynamic>{},
      createdAt: (json['createdAt'] ?? json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'type': type,
      'message': message,
      'actorLogin': actorLogin,
      'actorUid': actorUid,
      'metadata': metadata,
      'createdAt': createdAt,
    };
  }

  TaskActivityEntity toEntity() {
    final parsedType = TaskActivityType.values.firstWhere(
      (t) => t.name == type,
      orElse: () => TaskActivityType.updated,
    );
    return TaskActivityEntity(
      id: id,
      type: parsedType,
      message: message,
      actorLogin: actorLogin,
      actorUid: actorUid,
      metadata: metadata,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
    );
  }

  static String typeName(TaskActivityType type) => type.name;
}
