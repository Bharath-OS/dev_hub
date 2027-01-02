import 'package:dev_hub/features/workspace/domain/announcement_posting.dart';
import 'package:flutter_test/flutter_test.dart';

bool _canPost({
  required String githubId,
  required AnnouncementPosting posting,
  List<String> teamLeadIds = const ['20'],
}) {
  return canPostAnnouncement(
    githubId: githubId,
    adminId: '10',
    adminUids: const ['10'],
    memberUids: const ['10', '20', '30'],
    teamLeadIds: teamLeadIds,
    posting: posting,
  );
}

void main() {
  test('missing posting mode defaults to admins', () {
    expect(AnnouncementPosting.parse(null), AnnouncementPosting.admins);
    expect(AnnouncementPosting.parse(''), AnnouncementPosting.admins);
  });

  test('admins can post in every mode', () {
    for (final mode in AnnouncementPosting.values) {
      expect(_canPost(githubId: '10', posting: mode), isTrue);
    }
  });

  test('team leads post only when the mode includes them', () {
    expect(
      _canPost(githubId: '20', posting: AnnouncementPosting.admins),
      isFalse,
    );
    expect(
      _canPost(githubId: '20', posting: AnnouncementPosting.teamLeads),
      isTrue,
    );
    expect(
      _canPost(githubId: '20', posting: AnnouncementPosting.everyone),
      isTrue,
    );
  });

  test('members post only when everyone can post', () {
    expect(
      _canPost(githubId: '30', posting: AnnouncementPosting.admins),
      isFalse,
    );
    expect(
      _canPost(githubId: '30', posting: AnnouncementPosting.teamLeads),
      isFalse,
    );
    expect(
      _canPost(githubId: '30', posting: AnnouncementPosting.everyone),
      isTrue,
    );
  });

  test('people outside the workspace cannot post', () {
    expect(
      _canPost(githubId: '99', posting: AnnouncementPosting.everyone),
      isFalse,
    );
  });

  test('a later member still sees messages written before they joined', () {
    final history = ['before-join', 'after-join'];
    expect(announcementHistoryForMember(history), history);
  });
}
