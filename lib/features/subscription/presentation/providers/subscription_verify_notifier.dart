import 'package:dev_hub/features/subscription/data/repository/subscription_verify_repository.dart';
import 'package:dev_hub/features/subscription/domain/payments_error_messages.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/subscription_verify_result.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SubscriptionVerifyPhase { idle, verifying, success, failure }

class SubscriptionVerifyState {
  final SubscriptionVerifyPhase phase;
  final String? message;
  final SubscriptionVerifyResult? result;

  const SubscriptionVerifyState({
    this.phase = SubscriptionVerifyPhase.idle,
    this.message,
    this.result,
  });

  SubscriptionVerifyState copyWith({
    SubscriptionVerifyPhase? phase,
    String? message,
    SubscriptionVerifyResult? result,
    bool clearResult = false,
  }) {
    return SubscriptionVerifyState(
      phase: phase ?? this.phase,
      message: message,
      result: clearResult ? null : (result ?? this.result),
    );
  }
}

class SubscriptionVerifyNotifier extends Notifier<SubscriptionVerifyState> {
  final Set<String> _reconciledUids = {};

  @override
  SubscriptionVerifyState build() => const SubscriptionVerifyState();

  SubscriptionVerifyRepository get _repository =>
      ref.read(subscriptionVerifyRepositoryProvider);

  Future<SubscriptionVerifyResult?> verifyCheckout({
    String? paymentId,
    String? subscriptionId,
    String? signature,
  }) async {
    state = const SubscriptionVerifyState(
      phase: SubscriptionVerifyPhase.verifying,
      message: kVerifyingSubscriptionMessage,
    );
    final result = await _repository.verify(
      razorpayPaymentId: paymentId,
      razorpaySubscriptionId: subscriptionId,
      razorpaySignature: signature,
    );
    return result.fold(
      (message) {
        state = SubscriptionVerifyState(
          phase: SubscriptionVerifyPhase.failure,
          message: message,
        );
        return null;
      },
      (verified) {
        state = SubscriptionVerifyState(
          phase: verified.isProActive
              ? SubscriptionVerifyPhase.success
              : SubscriptionVerifyPhase.idle,
          message: verified.isProActive
              ? 'You are on Pro. Enjoy unlimited workspaces.'
              : kCheckoutVerifyPendingMessage,
          result: verified,
        );
        return verified;
      },
    );
  }

  /// Calls verify with no checkout args when Firestore still shows pending.
  Future<SubscriptionVerifyResult?> reconcilePendingIfNeeded({
    required String uid,
    required UserBillingSnapshot snapshot,
    bool force = false,
  }) async {
    if (uid.isEmpty || !snapshot.needsPendingVerification) {
      return null;
    }
    if (!force && _reconciledUids.contains(uid)) {
      return null;
    }
    _reconciledUids.add(uid);
    return verifyCheckout();
  }

  Future<SubscriptionVerifyResult?> retry() =>
      verifyCheckout(paymentId: null, subscriptionId: null, signature: null);

  void reset() {
    state = const SubscriptionVerifyState();
  }
}

final subscriptionVerifyRepositoryProvider =
    Provider<SubscriptionVerifyRepository>(
      (ref) => SubscriptionVerifyRepository(),
    );

final subscriptionVerifyProvider =
    NotifierProvider<SubscriptionVerifyNotifier, SubscriptionVerifyState>(
      SubscriptionVerifyNotifier.new,
    );
