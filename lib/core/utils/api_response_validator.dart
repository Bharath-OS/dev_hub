import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import '../errors/failures.dart';

class ApiResponseValidator {
  /// Validates a response and returns either a [Failure] or the [Response] itself.
  ///
  /// You can provide [validCodes] to customize which status codes are considered
  /// successful (defaults to 200 and 201).
  static Either<Failure, Response<T>> validate<T>(
    Response<T> response, {
    List<int> validCodes = const [200, 201],
  }) {
    final statusCode = response.statusCode;

    if (validCodes.contains(statusCode)) {
      return right(response);
    }

    switch (statusCode) {
      case 400:
        return left(
          Failure(
            _githubMessage(response) ??
                'Bad request. Please check your input parameters.',
          ),
        );
      case 401:
        return left(Failure('Unauthorized. Please check your access token.'));
      case 403:
        return left(
          Failure(
            _githubMessage(response) ??
                'Forbidden. You might have hit the GitHub rate limit.',
          ),
        );
      case 404:
        return left(
          Failure(
            _githubMessage(response) ??
                'The requested resource was not found.',
          ),
        );
      case 422:
        return left(Failure(_friendlyValidationMessage(response)));
      case 500:
        return left(
          Failure('Internal server error. GitHub might be having issues.'),
        );
      case 503:
        return left(Failure('Service unavailable. Please try again later.'));
      default:
        if (statusCode != null && statusCode >= 500) {
          return left(
            Failure('Server error ($statusCode). Please try again later.'),
          );
        }
        return left(
          Failure(
            _githubMessage(response) ??
                response.statusMessage ??
                'Unexpected error occurred ($statusCode)',
          ),
        );
    }
  }

  /// Pulls GitHub's top-level `message` when the body is a map.
  static String? _githubMessage(Response<dynamic> response) {
    final data = response.data;
    if (data is Map && data['message'] is String) {
      final message = (data['message'] as String).trim();
      if (message.isNotEmpty &&
          message.toLowerCase() != 'validation failed') {
        return message;
      }
    }
    return null;
  }

  /// Maps GitHub 422 bodies to actionable copy (duplicate team, bad assignees…).
  static String _friendlyValidationMessage(Response<dynamic> response) {
    final data = response.data;
    if (data is! Map) {
      return 'Validation failed. Check your data format.';
    }

    final errors = data['errors'];
    if (errors is! List || errors.isEmpty) {
      return _githubMessage(response) ??
          'Validation failed. Check your data format.';
    }

    final parts = <String>[];
    for (final raw in errors) {
      if (raw is! Map) continue;
      final field = (raw['field'] ?? '').toString();
      final code = (raw['code'] ?? '').toString();
      final resource = (raw['resource'] ?? '').toString();
      final message = (raw['message'] ?? '').toString();

      if (code == 'already_exists' &&
          (field == 'name' || resource.toLowerCase() == 'team')) {
        parts.add('A team with this name already exists in the organization.');
        continue;
      }
      if (field == 'assignees' || field == 'assignee') {
        parts.add(
          'One or more assignees cannot be added — they need access to this repository.',
        );
        continue;
      }
      if (field == 'milestone') {
        parts.add('The selected milestone is invalid for this repository.');
        continue;
      }
      if (message.isNotEmpty) {
        parts.add(message);
        continue;
      }
      if (field.isNotEmpty && code.isNotEmpty) {
        parts.add('$field: $code');
      }
    }

    if (parts.isEmpty) {
      return _githubMessage(response) ??
          'Validation failed. Check your data format.';
    }
    return parts.toSet().join(' ');
  }
}
