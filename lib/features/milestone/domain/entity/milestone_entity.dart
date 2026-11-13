class MilestoneEntity {
  final String id;
  final String workspaceId;
  final String title;
  final String description;
  final DateTime? dueDate;
  final String state;
  final int openIssueCount;
  final int closedIssueCount;
  final String owner;
  final String repo;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MilestoneEntity({
    required this.id,
    required this.workspaceId,
    required this.title,
    required this.description,
    required this.state,
    required this.openIssueCount,
    required this.closedIssueCount,
    required this.owner,
    required this.repo,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate,
  });

  int get totalIssueCount => openIssueCount + closedIssueCount;

  /// Closed / total. Zero when there are no linked issues.
  double get progress {
    final total = totalIssueCount;
    if (total <= 0) return 0;
    return closedIssueCount / total;
  }

  bool get isOpen => state == 'open';
  bool get isClosed => state == 'closed';

  /// Open milestone whose due date is before today (calendar day).
  bool get isOverdue {
    if (isClosed || dueDate == null) return false;
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.isBefore(today);
  }

  /// Whole days past due; 0 if due today or not overdue.
  int get daysOverdue {
    if (!isOverdue || dueDate == null) return 0;
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(due).inDays;
  }

  MilestoneEntity copyWith({
    String? id,
    String? workspaceId,
    String? title,
    String? description,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? state,
    int? openIssueCount,
    int? closedIssueCount,
    String? owner,
    String? repo,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MilestoneEntity(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      state: state ?? this.state,
      openIssueCount: openIssueCount ?? this.openIssueCount,
      closedIssueCount: closedIssueCount ?? this.closedIssueCount,
      owner: owner ?? this.owner,
      repo: repo ?? this.repo,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
