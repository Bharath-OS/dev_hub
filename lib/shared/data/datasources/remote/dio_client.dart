import 'package:dev_hub/core/errors/dio_failure_mapper.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/params/api_params.dart';
import 'package:dev_hub/shared/data/datasources/local/token_manager.dart';
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'api_client.dart';
import 'api_interceptor.dart';

class DioClient implements ApiClientInterface {
  final Dio _dio;
  final String _baseURL;
  final TokenManager _tokenManager;

  DioClient({
    required this._dio,
    required this._baseURL,
    required this._tokenManager,
  }) {
    _configureDio();
  }

  void _configureDio() {
    _dio.options.baseUrl = _baseURL;
    _dio.options.connectTimeout = Duration(seconds: 5);
    _dio.options.receiveTimeout = Duration(seconds: 3);
    _dio.interceptors.add(ApiInterceptor(_tokenManager));
  }

  /// Uses the sign-in token when the caller has one. Login reads the GitHub
  /// profile before that token is stored locally.
  Map<String, dynamic>? _authorizationHeader(ApiParams params) {
    final accessToken = params.accessToken?.trim() ?? '';
    if (accessToken.isEmpty) return null;
    return {'Authorization': 'token $accessToken'};
  }

  @override
  Future<Either<Failure, Response<dynamic>>> get(ApiParams params) async {
    try {
      final response = await _dio.get(
        params.endpoint,
        queryParameters: params.queryParams,
        options: Options(
          validateStatus: (status) => true, // Don't throw for 404, etc.
          headers: _authorizationHeader(params),
        ),
      );
      return right(response);
    } on DioException catch (error) {
      return left(mapDioException(error));
    } catch (e) {
      return left(mapUnknownHttpError(e));
    }
  }

  @override
  Future<Either<Failure, Response<dynamic>>> post(ApiParams params) async {
    try {
      final response = await _dio.post(
        params.endpoint,
        data: params.data,
        options: Options(validateStatus: (status) => true),
      );
      return right(response);
    } on DioException catch (error) {
      return left(mapDioException(error));
    } catch (e) {
      return left(mapUnknownHttpError(e));
    }
  }

  @override
  Future<Either<Failure, Response<dynamic>>> put(ApiParams params) async {
    try {
      final response = await _dio.put(
        params.endpoint,
        data: params.data,
        options: Options(validateStatus: (status) => true),
      );
      return right(response);
    } on DioException catch (error) {
      return left(mapDioException(error));
    } catch (e) {
      return left(mapUnknownHttpError(e));
    }
  }

  @override
  Future<Either<Failure, Response<dynamic>>> patch(ApiParams params) async {
    try {
      final response = await _dio.patch(
        params.endpoint,
        data: params.data,
        queryParameters: params.queryParams,
        options: Options(validateStatus: (status) => true),
      );
      return right(response);
    } on DioException catch (error) {
      return left(mapDioException(error));
    } catch (e) {
      return left(mapUnknownHttpError(e));
    }
  }

  @override
  Future<Either<Failure, Response<dynamic>>> delete(ApiParams params) async {
    try {
      final response = await _dio.delete(
        params.endpoint,
        queryParameters: params.queryParams,
        options: Options(validateStatus: (status) => true),
      );
      return right(response);
    } on DioException catch (error) {
      return left(mapDioException(error));
    } catch (e) {
      return left(mapUnknownHttpError(e));
    }
  }
}
