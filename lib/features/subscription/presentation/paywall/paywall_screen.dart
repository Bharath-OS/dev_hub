import 'dart:async';

import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:dev_hub/features/subscription/domain/billing_callable_message.dart';
import 'package:dev_hub/features/subscription/domain/customer_contact_normalizer.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_catalog_plan.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'package:dev_hub/features/subscription/domain/razorpay_payment_gateway.dart';
import 'package:dev_hub/features/subscription/domain/subscription_plan.dart';
import 'package:dev_hub/features/subscription/domain/user_billing_snapshot.dart';
import 'package:dev_hub/features/subscription/presentation/paywall/paywall_content.dart';
import 'package:dev_hub/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  final _phoneController = TextEditingController();

  List<RazorpayCatalogPlan> _plans = [];
  String? _selectedPlanId;
  PaywallUiPhase _phase = PaywallUiPhase.loadingPlans;
  String? _statusMessage;
  String? _errorMessage;
  String? _phoneErrorText;
  String? _storedContact;
  UserBillingSnapshot? _existingProBilling;
  StreamSubscription? _activationSub;
  Timer? _activationTimeout;
  bool _pendingReconcileStarted = false;
  RazorpayCheckoutResult? _lastCheckoutSuccess;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_clearPhoneErrorOnEdit);
    _loadPlans();
    _hydrateContact();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshBillingFromProvider();
    });
  }

  void _clearPhoneErrorOnEdit() {
    if (_phoneErrorText == null) return;
    setState(() => _phoneErrorText = null);
  }

  void _refreshBillingFromProvider() {
    final uid = _firebaseUid;
    if (uid == null || uid.isEmpty) return;
    ref.read(userBillingSnapshotProvider(uid)).whenData(_applyBillingSnapshot);
  }

  Future<void> _hydrateContact() async {
    final saved = await ref.read(customerContactLocalStoreProvider).read();
    if (!mounted) return;
    setState(() => _storedContact = saved);
    if (saved != null) {
      _phoneController.text = saved;
    }
  }

  void _applyBillingSnapshot(UserBillingSnapshot snapshot) {
    if (snapshot.plan == SubscriptionPlan.pro) {
      if (_phase == PaywallUiPhase.paying ||
          _phase == PaywallUiPhase.verifying ||
          _phase == PaywallUiPhase.activating) {
        return;
      }
      if (_phase == PaywallUiPhase.success) return;
      setState(() {
        _existingProBilling = snapshot;
        _phase = PaywallUiPhase.alreadySubscribed;
      });
      return;
    }
    _maybeReconcilePending(snapshot);
  }

  Future<void> _maybeReconcilePending(
    UserBillingSnapshot snapshot, {
    bool force = false,
  }) async {
    final uid = _firebaseUid;
    if (uid == null || uid.isEmpty) return;
    if (_pendingReconcileStarted) return;
    if (!snapshot.needsPendingVerification) return;
    if (_phase == PaywallUiPhase.paying ||
        _phase == PaywallUiPhase.verifying ||
        _phase == PaywallUiPhase.activating ||
        _phase == PaywallUiPhase.success) {
      return;
    }
    _pendingReconcileStarted = true;
    setState(() {
      _phase = PaywallUiPhase.verifying;
      _statusMessage = kVerifyingSubscriptionMessage;
      _errorMessage = null;
    });
    final verified = await ref
        .read(subscriptionVerifyProvider.notifier)
        .reconcilePendingIfNeeded(uid: uid, snapshot: snapshot, force: force);
    if (!mounted) return;
    ref.invalidate(userBillingSnapshotProvider(uid));
    if (verified?.isProActive == true) {
      setState(() {
        _phase = PaywallUiPhase.success;
        _statusMessage = 'You are on Pro. Enjoy unlimited workspaces.';
      });
      return;
    }
    final verifyState = ref.read(subscriptionVerifyProvider);
    if (verifyState.phase == SubscriptionVerifyPhase.failure) {
      setState(() {
        _phase = PaywallUiPhase.error;
        _statusMessage =
            verifyState.message ?? kVerifySubscriptionFailedMessage;
      });
      return;
    }
    setState(() {
      _phase = PaywallUiPhase.ready;
      _statusMessage = null;
    });
  }

  @override
  void dispose() {
    _activationSub?.cancel();
    _activationTimeout?.cancel();
    _phoneController.dispose();
    super.dispose();
  }

  String? get _firebaseUid {
    return userFromAuthState(context.read<AuthBloc>().state)?.id;
  }

  String get _profileEmail {
    return userFromAuthState(context.read<AuthBloc>().state)?.email ?? '';
  }

  Future<void> _loadPlans() async {
    setState(() {
      if (_phase != PaywallUiPhase.alreadySubscribed) {
        _phase = PaywallUiPhase.loadingPlans;
      }
      _errorMessage = null;
      if (_phase != PaywallUiPhase.activating &&
          _phase != PaywallUiPhase.verifying) {
        _statusMessage = null;
      }
    });
    final result = await ref
        .read(subscriptionPlansRepositoryProvider)
        .fetchPlans();
    if (!mounted) return;
    result.fold(
      (message) {
        setState(() {
          _plans = [];
          _errorMessage = message;
          if (_phase != PaywallUiPhase.alreadySubscribed) {
            _phase = PaywallUiPhase.ready;
          }
        });
      },
      (plans) {
        final yearly = plans.where((p) => p.isYearly).toList();
        final monthly = plans.where((p) => p.isMonthly).toList();
        final sorted = [
          ...yearly,
          ...monthly,
          ...plans.where((p) => !p.isYearly && !p.isMonthly),
        ];
        if (sorted.isEmpty) {
          setState(() {
            _plans = [];
            _selectedPlanId = null;
            _errorMessage = 'No subscription plans available yet';
            if (_phase == PaywallUiPhase.loadingPlans) {
              _phase = PaywallUiPhase.ready;
            }
          });
          return;
        }
        final defaultId = yearly.isNotEmpty
            ? yearly.first.id
            : (monthly.isNotEmpty ? monthly.first.id : sorted.first.id);
        setState(() {
          _plans = sorted;
          _selectedPlanId = defaultId;
          if (_phase == PaywallUiPhase.loadingPlans) {
            _phase = PaywallUiPhase.ready;
          }
        });
      },
    );
  }

  bool get _needsPhoneField {
    final normalized = CustomerContactNormalizer.normalize(
      _phoneController.text,
    );
    if (CustomerContactNormalizer.isValid(normalized)) return false;
    return !CustomerContactNormalizer.isValid(_storedContact);
  }

  Future<String?> _resolveContact() async {
    final fromField = CustomerContactNormalizer.normalize(
      _phoneController.text,
    );
    if (CustomerContactNormalizer.isValid(fromField)) {
      await ref.read(customerContactLocalStoreProvider).write(fromField!);
      _storedContact = fromField;
      return fromField;
    }
    if (CustomerContactNormalizer.isValid(_storedContact)) {
      return _storedContact;
    }
    return null;
  }

  Future<void> _subscribe() async {
    if (_phase == PaywallUiPhase.success ||
        _phase == PaywallUiPhase.alreadySubscribed) {
      Navigator.of(context).maybePop();
      return;
    }

    final planId = _selectedPlanId;
    if (planId == null) return;

    final uid = _firebaseUid;
    if (uid != null && uid.isNotEmpty) {
      UserBillingSnapshot? billing = ref
          .read(userBillingSnapshotProvider(uid))
          .asData
          ?.value;
      if (billing == null) {
        try {
          billing = await ref.read(userBillingSnapshotProvider(uid).future);
        } catch (_) {
          if (!mounted) return;
          setState(() {
            _statusMessage = 'Could not check your plan. Please try again.';
          });
          return;
        }
      }
      if (!mounted) return;
      final loaded = billing;
      if (loaded == null) return;
      if (loaded.plan == SubscriptionPlan.pro) {
        _applyBillingSnapshot(loaded);
        return;
      }
      if (loaded.needsPendingVerification ||
          _phase == PaywallUiPhase.verifying ||
          _phase == PaywallUiPhase.activating) {
        _pendingReconcileStarted = false;
        await _maybeReconcilePending(loaded);
        return;
      }
    }

    final contact = await _resolveContact();
    if (contact == null) {
      setState(() {
        _phoneErrorText = 'Enter a valid mobile number to continue.';
        _statusMessage = null;
      });
      return;
    }

    setState(() {
      _phase = PaywallUiPhase.paying;
      _statusMessage = null;
      _phoneErrorText = null;
      _errorMessage = null;
    });

    final gateway = ref.read(razorpayPaymentGatewayProvider);
    final prepared = await gateway.prepareCheckout(
      planId: planId,
      customerContact: contact,
      customerEmail: _profileEmail,
    );

    if (!mounted) return;

    await prepared.fold(
      (message) async {
        setState(() {
          _phase = PaywallUiPhase.error;
          _statusMessage = message;
        });
      },
      (request) async {
        final result = await gateway.openCheckout(request);
        if (!mounted) return;
        switch (result.outcome) {
          case RazorpayCheckoutOutcome.success:
            await _verifyAfterCheckout(result);
          case RazorpayCheckoutOutcome.pending:
            _beginActivationWait(result.message ?? 'Activating your Pro plan…');
          case RazorpayCheckoutOutcome.cancelled:
            setState(() {
              _phase = PaywallUiPhase.ready;
              _statusMessage = result.message ?? 'Payment cancelled';
            });
          case RazorpayCheckoutOutcome.failure:
            setState(() {
              _phase = PaywallUiPhase.ready;
              _statusMessage = result.message ?? 'Payment failed';
            });
          case RazorpayCheckoutOutcome.notConfigured:
            setState(() {
              _phase = PaywallUiPhase.error;
              _statusMessage = result.message ?? kPaymentsUnavailableMessage;
            });
        }
      },
    );
  }

  Future<void> _verifyAfterCheckout(RazorpayCheckoutResult result) async {
    _lastCheckoutSuccess = result;
    setState(() {
      _phase = PaywallUiPhase.verifying;
      _statusMessage = kVerifyingSubscriptionMessage;
      _errorMessage = null;
    });

    final verified = await ref
        .read(subscriptionVerifyProvider.notifier)
        .verifyCheckout(
          paymentId: result.paymentId,
          subscriptionId: result.subscriptionId,
          signature: result.signature,
        );
    if (!mounted) return;

    final uid = _firebaseUid;
    if (uid != null && uid.isNotEmpty) {
      ref.invalidate(userBillingSnapshotProvider(uid));
    }

    if (verified?.isProActive == true) {
      setState(() {
        _phase = PaywallUiPhase.success;
        _statusMessage = 'You are on Pro. Enjoy unlimited workspaces.';
      });
      return;
    }

    final verifyState = ref.read(subscriptionVerifyProvider);
    if (verifyState.phase == SubscriptionVerifyPhase.failure) {
      setState(() {
        _phase = PaywallUiPhase.error;
        _statusMessage =
            verifyState.message ?? kVerifySubscriptionFailedMessage;
      });
      return;
    }

    // Still pending / non-pro — keep watching Firestore for webhook catch-up.
    _beginActivationWait(
      verified == null
          ? kVerifyingSubscriptionMessage
          : 'Activating your Pro plan…',
    );
  }

  Future<void> _retryVerify() async {
    final last = _lastCheckoutSuccess;
    if (last != null) {
      await _verifyAfterCheckout(last);
      return;
    }
    setState(() {
      _phase = PaywallUiPhase.verifying;
      _statusMessage = kVerifyingSubscriptionMessage;
      _errorMessage = null;
    });
    final verified = await ref
        .read(subscriptionVerifyProvider.notifier)
        .retry();
    if (!mounted) return;
    final uid = _firebaseUid;
    if (uid != null && uid.isNotEmpty) {
      ref.invalidate(userBillingSnapshotProvider(uid));
    }
    if (verified?.isProActive == true) {
      setState(() {
        _phase = PaywallUiPhase.success;
        _statusMessage = 'You are on Pro. Enjoy unlimited workspaces.';
      });
      return;
    }
    final verifyState = ref.read(subscriptionVerifyProvider);
    setState(() {
      _phase = PaywallUiPhase.error;
      _statusMessage = verifyState.message ?? kVerifySubscriptionFailedMessage;
    });
  }

  void _beginActivationWait(String message) {
    final uid = _firebaseUid;
    setState(() {
      _phase = PaywallUiPhase.activating;
      _statusMessage = message;
    });
    _activationSub?.cancel();
    _activationTimeout?.cancel();
    if (uid == null || uid.isEmpty) {
      setState(() {
        _phase = PaywallUiPhase.ready;
        _statusMessage =
            'Payment received. Sign in again if your plan does not update.';
      });
      return;
    }

    _activationTimeout = Timer(const Duration(seconds: 90), () {
      if (!mounted || _phase != PaywallUiPhase.activating) return;
      setState(() {
        _phase = PaywallUiPhase.ready;
        _statusMessage =
            'Still activating. Tap Restore / refresh status in a minute.';
      });
    });

    _activationSub = ref
        .read(userBillingDatasourceProvider)
        .watchBilling(uid)
        .listen((snapshot) {
          if (!mounted || _phase != PaywallUiPhase.activating) return;
          if (snapshot.plan == SubscriptionPlan.pro) {
            _activationTimeout?.cancel();
            setState(() {
              _phase = PaywallUiPhase.success;
              _statusMessage = 'You are on Pro. Enjoy unlimited workspaces.';
            });
          }
        });
  }

  Future<void> _restoreStatus() async {
    final uid = _firebaseUid;
    if (uid == null || uid.isEmpty) return;
    String? refreshError;
    try {
      await ref
          .read(subscriptionCallableDatasourceProvider)
          .refreshRazorpaySubscription();
    } catch (error) {
      refreshError = billingCallableMessage(
        error,
        fallback: 'Could not refresh billing. Please try again.',
      );
    }
    ref.invalidate(userBillingSnapshotProvider(uid));
    await _loadPlans();
    if (!mounted) return;
    UserBillingSnapshot snapshot;
    try {
      snapshot = await ref.read(userBillingSnapshotProvider(uid).future);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            refreshError ?? 'Could not refresh billing. Please try again.';
      });
      return;
    }
    if (!mounted) return;
    if (snapshot.plan == SubscriptionPlan.pro) {
      setState(() {
        _phase = PaywallUiPhase.success;
        _statusMessage = refreshError ?? 'Your Pro plan is active.';
      });
      return;
    }
    if (snapshot.needsPendingVerification) {
      _pendingReconcileStarted = false;
      await _maybeReconcilePending(snapshot, force: true);
      if (!mounted || refreshError == null) return;
      if (_phase == PaywallUiPhase.ready) {
        setState(() => _statusMessage = refreshError);
      }
      return;
    }
    setState(() {
      _statusMessage =
          refreshError ?? 'Plan status refreshed. You are on Free.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = _firebaseUid ?? '';
    ref.listen(userBillingSnapshotProvider(uid), (previous, next) {
      next.whenData(_applyBillingSnapshot);
    });

    return Scaffold(
      backgroundColor: Colors.white,
      body: PaywallContent(
        plans: _plans,
        selectedPlanId: _selectedPlanId,
        phase: _phase,
        statusMessage: _statusMessage,
        errorMessage: _errorMessage,
        phoneErrorText: _phoneErrorText,
        showPhoneField: _needsPhoneField,
        phoneController: _phoneController,
        existingProBilling: _existingProBilling,
        onClose: () => Navigator.of(context).maybePop(),
        onRetryLoad: _loadPlans,
        onRestoreStatus: _restoreStatus,
        onRetryVerify: _phase == PaywallUiPhase.error ? _retryVerify : null,
        onPlanSelected: (id) => setState(() => _selectedPlanId = id),
        onSubscribe: _subscribe,
      ),
    );
  }
}
