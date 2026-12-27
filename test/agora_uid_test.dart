import 'package:dev_hub/features/calls/domain/agora_uid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('agoraUidFromFirebaseAuth', () {
    test('is stable for a given firebase uid', () {
      const uid = '226caQMEW4eqmDxlWHY72eUStw83';
      expect(agoraUidFromFirebaseAuth(uid), agoraUidFromFirebaseAuth(uid));
    });

    test('returns a positive 31-bit int', () {
      final rtc = agoraUidFromFirebaseAuth('p9GapXyZoAfWMVXjgcCprgXKkRV2');
      expect(rtc, greaterThan(0));
      expect(rtc, lessThanOrEqualTo(0x7fffffff));
    });

    test('never returns zero', () {
      // Empty is rejected; probe many short strings for collision with 0.
      for (var i = 0; i < 200; i++) {
        expect(agoraUidFromFirebaseAuth('u$i'), isNot(0));
      }
    });

    test('rejects empty uid', () {
      expect(() => agoraUidFromFirebaseAuth(''), throwsArgumentError);
      expect(() => agoraUidFromFirebaseAuth('   '), throwsArgumentError);
    });

    test('matches known FNV-1a fixture used by Python tests', () {
      // Keep in sync with functions/tests/test_agora_uid.py
      expect(agoraUidFromFirebaseAuth('user-1'), 1968404852);
    });
  });
}
