import 'package:dev_hub/features/calls/domain/call_ringtone_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('NoOpCallRingtoneService lifecycle is safe', () async {
    const service = NoOpCallRingtoneService();
    await service.playOutgoingRingback();
    await service.playIncomingRingtone();
    await service.stop();
    await service.dispose();
  });
}