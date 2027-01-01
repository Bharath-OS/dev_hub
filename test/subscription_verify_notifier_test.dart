import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/subscription_verify_result.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_verify_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockVerifyRepo extends Mock implements SubscriptionVerifyRepository {}

void main() {
  late _MockVerifyRepo repo;
  late ProviderContainer container;

  setUp(() {
    repo = _MockVerifyRepo();
    container = ProviderContainer(
      overrides: [subscriptionVerifyRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  test('verifyCheckout success sets pro state', () async {
    when(
      () => repo.verify(
        razorpayPaymentId: 'pay_1',
        razorpaySubscriptionId: 'sub_1',
        razorpaySignature: 'sig_1',
      ),
    ).thenAnswer(
      (_) async =>
          right(const SubscriptionVerifyResult(plan: 'pro', status: 'active')),
    );

    final notifier = container.read(subscriptionVerifyProvider.notifier);
    final result = await notifier.verifyCheckout(
      paymentId: 'pay_1',
      subscriptionId: 'sub_1',
      signature: 'sig_1',
    );

    expect(result?.isProActive, isTrue);
    final state = container.read(subscriptionVerifyProvider);
    expect(state.phase, SubscriptionVerifyPhase.success);
    expect(state.message, contains('Pro'));
  });

  test('verifyCheckout failure keeps clear message and allows retry', () async {
    when(
      () => repo.verify(
        razorpayPaymentId: any(named: 'razorpayPaymentId'),
        razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
        razorpaySignature: any(named: 'razorpaySignature'),
      ),
    ).thenAnswer((_) async => left(kVerifySubscriptionFailedMessage));

    final notifier = container.read(subscriptionVerifyProvider.notifier);
    final result = await notifier.verifyCheckout(
      paymentId: 'pay_1',
      subscriptionId: 'sub_1',
      signature: 'sig_1',
    );

    expect(result, isNull);
    expect(
      container.read(subscriptionVerifyProvider).phase,
      SubscriptionVerifyPhase.failure,
    );
    expect(
      container.read(subscriptionVerifyProvider).message,
      kVerifySubscriptionFailedMessage,
    );

    when(
      () => repo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).thenAnswer(
      (_) async =>
          right(const SubscriptionVerifyResult(plan: 'pro', status: 'active')),
    );
    final retried = await notifier.retry();
    expect(retried?.isProActive, isTrue);
  });

  test('reconcilePendingIfNeeded calls verify once for pending+id', () async {
    when(
      () => repo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).thenAnswer(
      (_) async =>
          right(const SubscriptionVerifyResult(plan: 'pro', status: 'active')),
    );

    final notifier = container.read(subscriptionVerifyProvider.notifier);
    const snapshot = UserBillingSnapshot(
      plan: SubscriptionPlan.free,
      status: 'pending',
      workspacesCreatedCount: 0,
      razorpaySubscriptionId: 'sub_pending',
    );

    final first = await notifier.reconcilePendingIfNeeded(
      uid: 'uid-1',
      snapshot: snapshot,
    );
    final second = await notifier.reconcilePendingIfNeeded(
      uid: 'uid-1',
      snapshot: snapshot,
    );

    expect(first?.isProActive, isTrue);
    expect(second, isNull);
    verify(
      () => repo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).called(1);
  });

  test('force reconcile verifies a pending payment again', () async {
    when(
      () => repo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).thenAnswer(
      (_) async => right(
        const SubscriptionVerifyResult(plan: 'free', status: 'pending'),
      ),
    );

    final notifier = container.read(subscriptionVerifyProvider.notifier);
    const snapshot = UserBillingSnapshot(
      plan: SubscriptionPlan.free,
      status: 'pending',
      workspacesCreatedCount: 0,
      razorpaySubscriptionId: 'sub_pending',
    );

    final first = await notifier.reconcilePendingIfNeeded(
      uid: 'uid-1',
      snapshot: snapshot,
    );
    expect(first?.isProActive, isFalse);
    expect(
      container.read(subscriptionVerifyProvider).phase,
      SubscriptionVerifyPhase.idle,
    );
    expect(
      container.read(subscriptionVerifyProvider).message,
      kCheckoutVerifyPendingMessage,
    );

    final blocked = await notifier.reconcilePendingIfNeeded(
      uid: 'uid-1',
      snapshot: snapshot,
    );
    expect(blocked, isNull);

    final restored = await notifier.reconcilePendingIfNeeded(
      uid: 'uid-1',
      snapshot: snapshot,
      force: true,
    );
    expect(restored?.status, 'pending');
    verify(
      () => repo.verify(
        razorpayPaymentId: null,
        razorpaySubscriptionId: null,
        razorpaySignature: null,
      ),
    ).called(2);
  });

  test('reconcilePendingIfNeeded skips when not pending', () async {
    final notifier = container.read(subscriptionVerifyProvider.notifier);
    final result = await notifier.reconcilePendingIfNeeded(
      uid: 'uid-1',
      snapshot: UserBillingSnapshot.free(),
    );
    expect(result, isNull);
    verifyNever(
      () => repo.verify(
        razorpayPaymentId: any(named: 'razorpayPaymentId'),
        razorpaySubscriptionId: any(named: 'razorpaySubscriptionId'),
        razorpaySignature: any(named: 'razorpaySignature'),
      ),
    );
  });
}
