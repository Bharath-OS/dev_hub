import 'package:cloud_functions/cloud_functions.dart';
import 'package:dev_hub/features/subscription/data/repository/subscription_plans_repository.dart';
import 'package:dev_hub/features/subscription/domain/payments_messages.dart';
import 'helpers/subscription_test_doubles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

void main() {
  late MockSubscriptionCallableDatasource datasource;
  late SubscriptionPlansRepository repository;

  setUp(() {
    datasource = MockSubscriptionCallableDatasource();
    repository = SubscriptionPlansRepository(datasource: datasource);
  });

  test('maps callable plans into catalog models', () async {
    when(() => datasource.listSubscriptionPlans()).thenAnswer(
      (_) async => {
        'plans': [
          {
            'id': 'plan_yearly',
            'name': 'Yearly',
            'amount': 399900,
            'currency': 'INR',
            'period': 'yearly',
            'interval': 1,
          },
        ],
      },
    );

    final result = await repository.fetchPlans();

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('expected right'), (plans) {
      expect(plans, hasLength(1));
      expect(plans.first.amountPaise, 399900);
      expect(plans.first.isYearly, isTrue);
    });
  });

  test('returns left when plans list missing', () async {
    when(
      () => datasource.listSubscriptionPlans(),
    ).thenAnswer((_) async => {'plans': 'bad'});

    final result = await repository.fetchPlans();
    expect(result.isLeft(), isTrue);
  });

  test('surfaces failed-precondition from callable', () async {
    when(() => datasource.listSubscriptionPlans()).thenThrow(
      FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Payments not configured yet',
        details: null,
      ),
    );

    final result = await repository.fetchPlans();
    expect(result.getLeft().toNullable(), kPaymentsUnavailableMessage);
  });

  test('does not pass through raw Cloud Functions messages', () async {
    when(() => datasource.listSubscriptionPlans()).thenThrow(
      FirebaseFunctionsException(
        code: 'internal',
        message: 'RAW stack [secret-plan-key]',
        details: null,
      ),
    );

    final result = await repository.fetchPlans();
    final left = result.getLeft().toNullable();
    expect(left, isNotNull);
    expect(left, isNot(contains('RAW')));
    expect(left, isNot(contains('secret-plan-key')));
    expect(left, 'Could not load plans');
  });
}
