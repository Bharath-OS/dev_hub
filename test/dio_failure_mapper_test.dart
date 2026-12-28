import 'package:dev_hub/core/errors/dio_failure_mapper.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapDioException', () {
    test('connection errors map to NetworkFailure', () {
      final failure = mapDioException(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionTimeout,
          message: 'RAW dio timeout dump',
        ),
      );
      expect(failure, isA<NetworkFailure>());
      expect(failure.message, isNot(contains('RAW')));
    });

    test('401/403 map to PermissionFailure', () {
      for (final status in [401, 403]) {
        final failure = mapDioException(
          DioException(
            requestOptions: RequestOptions(path: '/x'),
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: RequestOptions(path: '/x'),
              statusCode: status,
            ),
            message: 'Unauthorized RAW',
          ),
        );
        expect(failure, isA<PermissionFailure>());
        expect(failure.message, isNot(contains('RAW')));
      }
    });

    test('429 maps to rate-limit ValidationFailure', () {
      final failure = mapDioException(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/x'),
            statusCode: 429,
          ),
          message: 'rate limit RAW',
        ),
      );
      expect(failure, isA<ValidationFailure>());
      expect(failure.message.toLowerCase(), contains('too many'));
      expect(failure.message, isNot(contains('RAW')));
    });
  });
}
