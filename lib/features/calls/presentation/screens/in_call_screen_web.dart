import 'package:dev_hub/features/calls/domain/entity/team_call_entity.dart';
import 'package:dev_hub/features/calls/presentation/widgets/calls_mobile_only_placeholder.dart';
import 'package:material_ui/material_ui.dart';

class InCallScreen extends StatelessWidget {
  final TeamCallEntity call;
  final String localFirebaseUid;

  const InCallScreen({
    super.key,
    required this.call,
    required this.localFirebaseUid,
  });

  @override
  Widget build(BuildContext context) => const CallsMobileOnlyPlaceholder();
}
