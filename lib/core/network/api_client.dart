import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class TokenStorage {
  TokenStorage._();

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ApiConstants.jwtTokenKey, token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(ApiConstants.jwtTokenKey);
    if (token == null || token.trim().isEmpty) return null;
    return token;
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(ApiConstants.jwtTokenKey);
  }
}

class ApiClient {
  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await TokenStorage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final path = error.requestOptions.path;
          if (statusCode == 401 && !path.contains(ApiConstants.verifyOtp)) {
            await TokenStorage.clearToken();
          }
          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._internal();

  late final Dio _dio;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _execute(() => _dio.get(path, queryParameters: queryParameters));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    dynamic data,
  }) async {
    return _execute(() => _dio.post(path, data: data));
  }

  Future<Map<String, dynamic>> put(
    String path, {
    dynamic data,
  }) async {
    return _execute(() => _dio.put(path, data: data));
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    dynamic data,
  }) async {
    return _execute(() => _dio.patch(path, data: data));
  }

  Future<Map<String, dynamic>> _execute(
    Future<Response<dynamic>> Function() requestFn,
  ) async {
    try {
      final response = await requestFn();
      final body = response.data;
      if (body is Map<String, dynamic>) {
        if (body['success'] == false) {
          throw ApiException(
            (body['message'] ?? 'Request failed').toString(),
            statusCode: response.statusCode,
          );
        }
        return body;
      }
      throw const ApiException('Unexpected server response format.');
    } on DioException catch (e) {
      throw _mapDioError(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Unexpected error: $e');
    }
  }

  ApiException _mapDioError(DioException e) {
    final responseData = e.response?.data;
    final statusCode = e.response?.statusCode;

    if (responseData is Map<String, dynamic> &&
        responseData['message'] != null) {
      return ApiException(
        responseData['message'].toString(),
        statusCode: statusCode,
      );
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          'Connection timed out. Please ensure CareBuddy server is running on port ${ApiConstants.serverPort}.',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          'Cannot reach server at ${ApiConstants.baseUrl}. Ensure your phone and Mac are on the same Wi-Fi.',
          statusCode: statusCode,
        );
      default:
        return ApiException(
          e.message ?? 'Network request failed. Please try again.',
          statusCode: statusCode,
        );
    }
  }
}
