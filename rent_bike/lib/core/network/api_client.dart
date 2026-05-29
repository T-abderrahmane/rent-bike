import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_constants.dart';
import 'token_storage.dart';

class ApiClient {
  final http.Client _client = http.Client();

  Future<ApiResult> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool auth = true,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint').replace(queryParameters: queryParams);
    return _send(
      auth: auth,
      execute: (headers) => _client.get(uri, headers: headers),
    );
  }

  Future<ApiResult> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    return _send(
      auth: auth,
      execute: (headers) => _client.post(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<ApiResult> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    return _send(
      auth: auth,
      execute: (headers) => _client.put(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<ApiResult> _send({
    required bool auth,
    required Future<http.Response> Function(Map<String, String> headers) execute,
    bool retryOnUnauthorized = true,
  }) async {
    try {
      final response = await execute(await _headers(auth));
      final result = _handleResponse(response);
      if (auth && retryOnUnauthorized && result.isUnauthorized && await refreshToken()) {
        final retryResponse = await execute(await _headers(auth));
        return _handleResponse(retryResponse);
      }
      return result;
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Connection error: $e',
        statusCode: 0,
      );
    }
  }

  Future<Map<String, String>> _headers(bool auth) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await TokenStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  ApiResult _handleResponse(http.Response response) {
    final isSuccessCode = response.statusCode >= 200 && response.statusCode < 300;
    if (response.body.trim().isEmpty) {
      return ApiResult(
        success: isSuccessCode,
        message: isSuccessCode ? 'Request completed successfully' : 'Request failed',
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final errorBlock = decoded['error'];
        final message = decoded['message'] as String? ??
            (errorBlock is Map<String, dynamic> ? errorBlock['message'] as String? : null) ??
            (isSuccessCode ? 'Request completed successfully' : 'Request failed');
        return ApiResult(
          success: decoded['success'] as bool? ?? isSuccessCode,
          data: decoded.containsKey('data') ? decoded['data'] : decoded,
          message: message,
          statusCode: response.statusCode,
        );
      }

      return ApiResult(
        success: isSuccessCode,
        data: decoded,
        message: isSuccessCode ? 'Request completed successfully' : 'Request failed',
        statusCode: response.statusCode,
      );
    } catch (_) {
      return ApiResult(
        success: isSuccessCode,
        data: response.body,
        message: isSuccessCode ? 'Request completed successfully' : 'Invalid response format',
        statusCode: response.statusCode,
      );
    }
  }

  Future<bool> refreshToken() async {
    final refreshToken = await TokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;

    final result = await post(
      ApiConstants.refreshToken,
      body: {'refreshToken': refreshToken},
      auth: false,
    );
    if (!result.success || result.data is! Map<String, dynamic>) return false;

    final data = result.data as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) return false;

    await TokenStorage.saveTokens(
      token: token,
      refreshToken: data['refreshToken'] as String? ?? refreshToken,
    );
    return true;
  }
}

class ApiResult {
  final bool success;
  final dynamic data;
  final String message;
  final int statusCode;

  const ApiResult({
    required this.success,
    this.data,
    required this.message,
    required this.statusCode,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
}
