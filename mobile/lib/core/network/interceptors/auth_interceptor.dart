import 'dart:async';
import 'package:dio/dio.dart';
import '../../config/api_config.dart';
import '../../constants/api_endpoints.dart';
import '../../exceptions/app_exceptions.dart';
import '../../logger/app_logger.dart';
import '../../storage/storage_service.dart';
import '../../../features/authentication/services/token_service.dart';

/// JWT auth interceptor for the ForenShield PHP REST API using Dio and FlutterSecureStorage.
///
/// Features:
/// - Injects the Bearer access token from [TokenService] (FlutterSecureStorage) into headers for non-auth requests.
/// - On 401 Unauthorized responses, automatically sends a `POST /refresh_token.php` request to renew the token.
/// - Stores the new access token (and refresh token, if returned) securely via [TokenService].
/// - Retries the original failed HTTP request with the new access token.
/// - If token refresh fails (or refresh token is expired/invalid), clears secure storage and triggers session cleanup.
class AuthInterceptor extends Interceptor {
  final StorageService _storage;
  final TokenService _tokenService;
  final void Function()? onSessionExpired;

  final Dio _refreshDio;
  final Dio _retryDio;

  AuthInterceptor(
    this._storage, {
    TokenService? tokenService,
    this.onSessionExpired,
    Dio? refreshDio,
    Dio? retryDio,
  }) : _tokenService = tokenService ?? TokenService(),
       _refreshDio =
           refreshDio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConfig.baseUrl,
               connectTimeout: ApiConfig.timeout,
               receiveTimeout: ApiConfig.timeout,
               sendTimeout: ApiConfig.timeout,
             ),
           ),
       _retryDio =
           retryDio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConfig.baseUrl,
               connectTimeout: ApiConfig.timeout,
               receiveTimeout: ApiConfig.timeout,
               sendTimeout: ApiConfig.timeout,
             ),
           );

  bool _isRefreshing = false;
  Completer<String?>? _refreshCompleter;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip token injection for public auth endpoints
    if (_isAuthEndpoint(options.path)) {
      return handler.next(options);
    }

    final token =
        await _tokenService.getToken() ?? await _storage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final requestOptions = err.requestOptions;

    // Intercept 401 Unauthorized errors on non-auth requests
    if (err.response?.statusCode == 401 &&
        !_isAuthEndpoint(requestOptions.path) &&
        requestOptions.extra['retried'] != true) {
      // Avoid duplicate refresh calls if a sibling request already rotated the access token
      final sent = requestOptions.headers['Authorization']?.toString();
      final current =
          await _tokenService.getToken() ?? await _storage.getAccessToken();
      if (current != null &&
          current.isNotEmpty &&
          sent != null &&
          sent != 'Bearer $current') {
        return _retryRequest(requestOptions, current, handler);
      }

      final refreshToken =
          await _tokenService.getRefreshToken() ??
          await _storage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        await _handleSessionExpired();
        return handler.next(err);
      }

      if (_isRefreshing) {
        final newToken = await _refreshCompleter?.future;
        if (newToken != null) {
          return _retryRequest(requestOptions, newToken, handler);
        } else {
          return handler.next(err);
        }
      }

      _isRefreshing = true;
      _refreshCompleter = Completer<String?>();

      try {
        AppLogger.i(
          'Attempting automatic JWT refresh via POST /refresh_token.php...',
        );

        _refreshDio.options.baseUrl = ApiConfig.baseUrl;
        final response = await _refreshDio.post(
          ApiEndpoints.refresh,
          data: {'refreshToken': refreshToken},
        );

        if (response.statusCode == 200 &&
            response.data is Map<String, dynamic>) {
          final data = response.data as Map<String, dynamic>;
          final newAccessToken = data['accessToken'] as String?;
          final newRefreshToken = data['refreshToken'] as String?;

          if (newAccessToken != null && newAccessToken.isNotEmpty) {
            // Save newly issued tokens securely via FlutterSecureStorage & StorageService
            await _tokenService.saveToken(newAccessToken);
            await _storage.saveAccessToken(newAccessToken);

            if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
              await _tokenService.saveRefreshToken(newRefreshToken);
              await _storage.saveRefreshToken(newRefreshToken);
            }

            AppLogger.i('Token refresh successful. Replacing expired token.');
            _refreshCompleter?.complete(newAccessToken);
            return _retryRequest(requestOptions, newAccessToken, handler);
          }
        }

        final status = response.statusCode ?? 0;
        if (status == 401 || status == 403 || status == 200) {
          // 401/403 or 200 payload missing accessToken => session is no longer valid.
          _refreshCompleter?.complete(null);
          await _handleSessionExpired();
          return handler.next(err);
        }

        // Transient non-auth status (e.g. 5xx): keep existing tokens and pass error through.
        _refreshCompleter?.complete(null);
        return handler.next(err);
      } on DioException catch (refreshErr, stackTrace) {
        final status = refreshErr.response?.statusCode;
        AppLogger.e(
          'Automatic token refresh failed (status: $status, type: ${refreshErr.type})',
          refreshErr,
          stackTrace,
        );
        _refreshCompleter?.complete(null);
        if (status == 401 || status == 403) {
          await _handleSessionExpired();
        }
        return handler.next(err);
      } catch (e, stackTrace) {
        AppLogger.e('Automatic token refresh failed', e, stackTrace);
        _refreshCompleter?.complete(null);
        return handler.next(err);
      } finally {
        _isRefreshing = false;
        _refreshCompleter = null;
      }
    } else {
      handler.next(err);
    }
  }

  Future<void> _handleSessionExpired() async {
    AppLogger.w(
      'Refresh token expired or invalid. Clearing session and redirecting to login.',
    );
    await _tokenService.removeToken();
    await _storage.clearSession();
    onSessionExpired?.call();
  }

  Future<void> _retryRequest(
    RequestOptions requestOptions,
    String token,
    ErrorInterceptorHandler handler,
  ) async {
    // Dio FormData streams cannot be finalized/dispatched a second time
    if (requestOptions.data is FormData) {
      return handler.reject(
        DioException(
          requestOptions: requestOptions,
          error: const ApiException('Please try uploading again.', 401),
        ),
      );
    }

    requestOptions.extra['retried'] = true;
    requestOptions.headers['Authorization'] = 'Bearer $token';

    final options = Options(
      method: requestOptions.method,
      headers: requestOptions.headers,
      extra: requestOptions.extra,
    );

    try {
      _retryDio.options.baseUrl = ApiConfig.baseUrl;
      final response = await _retryDio.request<dynamic>(
        requestOptions.path,
        data: requestOptions.data,
        queryParameters: requestOptions.queryParameters,
        options: options,
      );
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    } catch (e) {
      handler.reject(DioException(requestOptions: requestOptions, error: e));
    }
  }

  bool _isAuthEndpoint(String path) {
    const open = {
      ApiEndpoints.login,
      ApiEndpoints.register,
      ApiEndpoints.refresh,
      ApiEndpoints.verifyOtp,
      ApiEndpoints.forgotPassword,
      ApiEndpoints.resetPassword,
    };
    final cleanPath = path.split('?').first;
    return open.any(cleanPath.endsWith);
  }
}
