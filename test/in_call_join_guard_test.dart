import 'package:dev_hub/features/calls/domain/in_call_join_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('agora early-exit must mark joinFinished so remote end can close', () {
    final guard = InCallJoinGuard();
    // Simulates Agora-not-configured return via try/finally.
    guard.markJoinFinished();
    // Remote end after finished join is handled by the screen listen path,
    // not deferred — markRemoteEndWhileJoining only applies while joining.
    guard.markRemoteEndWhileJoining('ended');

    expect(guard.joinFinished, isTrue);
    expect(guard.endAfterJoin, isNull);
    expect(guard.shouldCloseForRemoteEnd, isFalse);
  });

  test('remote end while joining is deferred until joinFinished', () {
    final guard = InCallJoinGuard();
    guard.markRemoteEndWhileJoining('ended');
    expect(guard.shouldCloseForRemoteEnd, isFalse);
    expect(guard.endAfterJoin, 'ended');

    guard.markJoinFinished();
    expect(guard.shouldCloseForRemoteEnd, isTrue);
    expect(guard.endAfterJoin, 'ended');
  });

  test('cancel during join requires leaveChannel once join resolves', () {
    final guard = InCallJoinGuard();
    guard.markJoinCancelled();
    expect(guard.shouldLeaveImmediatelyAfterJoin, isTrue);

    guard.markJoinFinished();
    expect(guard.shouldLeaveImmediatelyAfterJoin, isTrue);
    // Cancel wins over deferred remote/listen close.
    guard.markListenLostWhileJoining();
    expect(guard.shouldCloseForListenLost, isFalse);
  });

  test('listen lost while joining closes after join without cancel', () {
    final guard = InCallJoinGuard();
    guard.markListenLostWhileJoining();
    expect(guard.shouldCloseForListenLost, isFalse);
    guard.markJoinFinished();
    expect(guard.shouldCloseForListenLost, isTrue);
    expect(guard.shouldLeaveImmediatelyAfterJoin, isFalse);
  });
}
