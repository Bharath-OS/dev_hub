import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_entity.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_profile.dart';
import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_status.dart';

/// How one stakeholder row should present identity on the admin list.
class StakeholderListIdentity {
  final String title;
  final String? subtitle;
  final String? photoUrl;
  final bool showAvatar;

  const StakeholderListIdentity({
    required this.title,
    required this.subtitle,
    required this.photoUrl,
    required this.showAvatar,
  });

  factory StakeholderListIdentity.from({
    required StakeholderEntity stakeholder,
    StakeholderProfile? profile,
  }) {
    final email = stakeholder.email;
    if (stakeholder.status == StakeholderStatus.pending) {
      return StakeholderListIdentity(
        title: email,
        subtitle: null,
        photoUrl: null,
        showAvatar: false,
      );
    }

    final name = profile?.displayName.trim() ?? '';
    final photo = profile?.photoUrl.trim() ?? '';
    final title = name.isNotEmpty ? name : email;
    final photoUrl = photo.isNotEmpty ? photo : null;

    if (stakeholder.status == StakeholderStatus.rejected) {
      return StakeholderListIdentity(
        title: title,
        subtitle: email,
        photoUrl: photoUrl,
        showAvatar: true,
      );
    }

    return StakeholderListIdentity(
      title: title,
      subtitle: name.isNotEmpty ? email : null,
      photoUrl: photoUrl,
      showAvatar: true,
    );
  }
}
