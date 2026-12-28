import 'package:dev_hub/features/stakeholders/domain/entity/stakeholder_invite_delivery.dart';
import 'package:dev_hub/features/stakeholders/presentation/widgets/stakeholder_delivery_status_chip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders Sending / Sent / Failed / Pending labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StakeholderDeliveryStatusChip(
                status: StakeholderInviteDeliveryStatus.sending,
              ),
              StakeholderDeliveryStatusChip(
                status: StakeholderInviteDeliveryStatus.sent,
              ),
              StakeholderDeliveryStatusChip(
                status: StakeholderInviteDeliveryStatus.failed,
                reason: 'Email authentication failed',
              ),
              StakeholderDeliveryStatusChip(
                status: StakeholderInviteDeliveryStatus.pending,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Sending'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });
}
