import 'dart:async';

import 'package:dev_hub/features/calls/domain/call_join_leave_coordinator.dart';
import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mock_call_engine.dart';

void main() {
  group('CallJoinLeaveCoordinator', () {
    test('leave during join is deferred until endJoin', () async {
      final gate = CallJoinLeaveCoordinator();
      gate.beginJoin();
      expect(gate.left, isFalse);

      final deferred = gate.leaveOrDefer();
      expect(deferred, isNotNull);
      expect(gate.leaveAfterJoin, isTrue);
      // Must not mark left while join is still open.
      expect(gate.left, isFalse);

      expect(gate.endJoin(), isTrue);
      expect(gate.leaveOrDefer(), isNull);
      gate.markLeaveComplete();
      expect(gate.left, isTrue);
      await deferred;
    });

    test('second leave after completed leave is a no-op future', () {
      final gate = CallJoinLeaveCoordinator();
      expect(gate.leaveOrDefer(), isNull);
      gate.markLeaveComplete();
      expect(gate.leaveOrDefer(), isNotNull);
    });

    test('leave after join without cancel proceeds immediately', () {
      final gate = CallJoinLeaveCoordinator();
      gate.beginJoin();
      expect(gate.endJoin(), isFalse);
      expect(gate.leaveOrDefer(), isNull);
    });

    test('deferred leave failure completes End awaiter with error', () async {
      final gate = CallJoinLeaveCoordinator();
      gate.beginJoin();
      final deferred = gate.leaveOrDefer();
      expect(deferred, isNotNull);

      expect(gate.endJoin(), isTrue);
      final leaveError = StateError('leave channel failed');
      gate.markLeaveFailed(leaveError);

      await expectLater(deferred, throwsA(same(leaveError)));
      expect(gate.left, isTrue);
    });
  });

  test(
    'leave after join-start but before join completes still leaves the channel',
    () async {
      final joinGate = Completer<void>();
      final leaveRequested = Completer<void>();
      late final MockCallEngine engine;
      engine = MockCallEngine()
        ..joinGate = joinGate
        ..afterJoinStarted = () async {
          // Simulates End after Agora resets left (beginJoin) but before
          // joinChannel returns — historically left stayed true and the
          // post-join leave became a no-op.
          unawaited(engine.leaveChannel());
          leaveRequested.complete();
        };

      final joinFuture = engine.joinChannel(
        token: 't',
        channelId: 'c',
        uid: 1,
        mediaType: CallMediaType.voice,
        appId: 'app',
      );

      await leaveRequested.future;
      expect(engine.joinCount, 0);
      expect(engine.leaveCount, 0);
      expect(engine.hasLeft, isFalse);

      joinGate.complete();
      await joinFuture;

      expect(engine.joinCount, 1);
      expect(engine.leaveCount, 1);
      expect(engine.hasLeft, isTrue);
    },
  );

  test(
    'deferred leave failure propagates to End caller awaiting leave',
    () async {
      final joinGate = Completer<void>();
      final leaveRequested = Completer<void>();
      final leaveError = StateError('agora leave failed');
      late final MockCallEngine engine;
      engine = MockCallEngine()
        ..leaveError = leaveError
        ..joinGate = joinGate
        ..afterJoinStarted = () async {
          leaveRequested.complete();
        };

      final joinFuture = engine.joinChannel(
        token: 't',
        channelId: 'c',
        uid: 1,
        mediaType: CallMediaType.voice,
        appId: 'app',
      );

      await leaveRequested.future;
      // End during join window — returns deferred future.
      final endFuture = engine.leaveChannel();

      joinGate.complete();
      // Join's deferred leave throws; End awaiter must see the same error
      // (not a silent success) so UI can show leaveFailed.
      await expectLater(endFuture, throwsA(same(leaveError)));
      await expectLater(joinFuture, throwsA(same(leaveError)));
      expect(engine.leaveCount, 1);
      expect(engine.hasLeft, isTrue);
    },
  );
}
