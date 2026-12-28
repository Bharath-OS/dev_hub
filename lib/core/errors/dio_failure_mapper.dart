import 'package:dev_hub/core/errors/failures.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Maps a [DioException] to a typed [Failure]. Never returns Dio's raw
/// `error.message` — that stays in the debug log only.
Failure mapDioException(DioException error) {
  debugPrint('Unmapped Dio error (hidden from user): ${error.message}');

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return NetworkFailure();
    case DioExceptionType.badResponse:
      return _fromStatusCode(error.response?.statusCode);
    case DioExceptionType.cancel:
      return ValidationFailure('The request was cancelled. Please try again.');
    case DioExceptionType.badCertificate:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.unknown:
      break;
  }

  final status = error.response?.statusCode;
  if (status != null) return _fromStatusCode(status);

  return NetworkFailure();
}

Failure mapUnknownHttpError(Object error) {
  debugPrint('Unmapped HTTP error (hidden from user): $error');
  if (error is DioException) return mapDioException(error);
  if (error is Failure) return error;
  return ServerFailure();
}

Failure _fromStatusCode(int? status) {
  switch (status) {
    case 401:
    case 403:
      return PermissionFailure();
    case 404:
      return NotFoundFailure();
    case 429:
      return ValidationFailure(
        'Too many requests. Please wait a moment and try again.',
      );
    case 500:
    case 502:
    case 503:
      return ServerFailure();
    default:
      return ServerFailure();
  }
}
