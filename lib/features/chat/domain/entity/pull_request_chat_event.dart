/// GitHub PR chat card events (matches task activity + webhook `type` strings).
enum PullRequestChatEvent {
  opened,
  merged,
  closed,
  approved,
  unknown;

  static PullRequestChatEvent fromWire(String? value) {
    return switch (value) {
      'prOpened' => PullRequestChatEvent.opened,
      'prMerged' => PullRequestChatEvent.merged,
      'prClosed' => PullRequestChatEvent.closed,
      'prApproved' => PullRequestChatEvent.approved,
      _ => PullRequestChatEvent.unknown,
    };
  }

  String get wireName => switch (this) {
        PullRequestChatEvent.opened => 'prOpened',
        PullRequestChatEvent.merged => 'prMerged',
        PullRequestChatEvent.closed => 'prClosed',
        PullRequestChatEvent.approved => 'prApproved',
        PullRequestChatEvent.unknown => 'updated',
      };
}