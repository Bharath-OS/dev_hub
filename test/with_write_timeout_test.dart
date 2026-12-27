import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/with_write_timeout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns action result when it completes in time', () async {
    final value = await withWriteTimeout(
      () async => 42,
      timeout: const Duration(seconds: 1),
    );
    expect(value, 42);
  });

  test('throws OfflineSyncFailure when action hangs past timeout', () async {
    expect(
      () => withWriteTimeout(
        () => Future<void>.delayed(const Duration(seconds: 5)),
        timeout: const Duration(milliseconds: 20),
      ),
      throwsA(
        isA<OfflineSyncFailure>().having(
          (f) => f.message,
          'message',
          contains('sync when you'),
        ),
      ),
    );
  });
}
