import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/cookie_jar.dart';
import '../storage/preferences.dart';
import 'api_exception.dart';

/// Central HTTP client. Attaches the encrypted session cookie, records new
/// cookies from every response (including errors), and keeps the base URL
/// configurable without rebuilding the dependency graph.
class ApiClient {
  ApiClient(this._preferences, this._cookies)
    : _dio = Dio(
        BaseOptions(
          baseUrl: _preferences.baseUrl ?? AppConfig.apiBaseUrl,
          connectTimeout: AppConfig.connectTimeout,
          receiveTimeout: AppConfig.receiveTimeout,
          sendTimeout: AppConfig.receiveTimeout,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'X-Requested-With': 'com.santohotel.santo_hotel',
          },
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final base = AppConfig.normaliseBaseUrl(
            _preferences.baseUrl ?? AppConfig.apiBaseUrl,
          );
          options.baseUrl = base;
          final uri = Uri.parse('$base${options.path}');
          final cookie = await _cookies.headerFor(uri);
          if (cookie != null) options.headers['Cookie'] = cookie;
          handler.next(options);
        },
        onResponse: (response, handler) async {
          await _saveCookies(response);
          handler.next(response);
        },
        onError: (error, handler) async {
          final response = error.response;
          if (response != null) await _saveCookies(response);
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final Preferences _preferences;
  final CookieJar _cookies;

  String get baseUrl =>
      AppConfig.normaliseBaseUrl(_preferences.baseUrl ?? AppConfig.apiBaseUrl);

  Future<void> _saveCookies(Response<dynamic> response) async {
    final headers = response.headers['set-cookie'];
    if (headers == null || headers.isEmpty) return;
    final uri = response.realUri;
    await _cookies.saveFromResponse(uri, headers);
  }

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        final response = await _dio.get<dynamic>(
          path,
          queryParameters: query,
          cancelToken: cancelToken,
        );
        return response.data as T;
      } on DioException catch (error) {
        // GETs are idempotent: ride out a flaky Wi-Fi/mobile handover or a
        // transient 5xx before surfacing the error. POSTs are never retried so
        // a booking or payment cannot be created twice.
        if (attempt < 2 &&
            !CancelToken.isCancel(error) &&
            _isRetryable(error)) {
          attempt++;
          await Future<void>.delayed(Duration(milliseconds: 350 * attempt));
          continue;
        }
        throw ApiException.fromDio(error);
      }
    }
  }

  static bool _isRetryable(DioException error) {
    switch (error.type) {
      // A connect/receive timeout means the host is unreachable or not
      // answering (wrong base URL, server down). Retrying those only triples
      // the wait before the guest sees an error, so fail fast and let the
      // user's Retry button decide. Connection refused/reset, on the other
      // hand, usually clears in milliseconds and is worth one more try.
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return false;
      case DioExceptionType.connectionError:
        return true;
      default:
        final status = error.response?.statusCode ?? 0;
        return status >= 500;
    }
  }

  Future<T> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: cancelToken,
      );
      return response.data as T;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<T> patch<T>(String path, {Object? body}) async {
    try {
      final response = await _dio.patch<dynamic>(path, data: body);
      return response.data as T;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> clearSession() => _cookies.clear();

  Uri resolve(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Uri.parse(path);
    }
    final clean = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$clean');
  }

  String resolveString(String path) => resolve(path).toString();
}
