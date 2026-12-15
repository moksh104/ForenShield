import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/exceptions/app_exceptions.dart';
import '../../../core/network/api_client.dart';
import '../../../models/auth_response_model.dart';
import '../../../models/user_model.dart';

/// Defines a contract for authentication operations.
abstract class AuthService {
  /// Authenticates a user with [email] and [password] via `POST /login.php`.
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  });

  /// Registers a new user via `POST /register.php`.
  Future<AuthResponseModel> register({
    required String email,
    required String password,
    required String displayName,
  });

  /// Requests a 6-digit password-reset OTP via `POST /forgot_password.php`.
  Future<bool> forgotPassword({required String email});

  /// Verifies a 6-digit OTP via `POST /verify_otp.php` and returns the one-time reset token.
  Future<String> verifyOtp({
    required String email,
    required String otpCode,
  });

  /// Completes a password reset via `POST /reset_password.php`.
  Future<bool> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  });

  /// Invalidates the user session via `POST /logout.php`.
  Future<void> logout({String? refreshToken});

  /// Fetches the authenticated user profile via `GET /current_user.php`.
  Future<UserModel> getCurrentUser();
}

/// Concrete Dio-based HTTP implementation of [AuthService].
class ApiAuthService implements AuthService {
  final ApiClient _apiClient;

  ApiAuthService(this._apiClient);

  bool _isTimeoutError(Object error) {
    if (error is TimeoutException) return true;
    if (error is DioException) {
      if (error.error is TimeoutException) return true;
      return error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout;
    }
    return false;
  }

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.login,
          data: {'email': email, 'password': password},
        );

        final data = response.data;
        if (data == null) {
          throw Exception('Invalid server response format.');
        }

        if (data.containsKey('error') && data['error'] != null) {
          throw Exception(data['error'].toString());
        }

        return AuthResponseModel.fromJson(data);
      } on DioException catch (e) {
        if (attempt == 0 && _isTimeoutError(e)) {
          continue;
        }
        if (e.error != null) {
          throw e.error!;
        }
        rethrow;
      } catch (e) {
        if (attempt == 0 && _isTimeoutError(e)) {
          continue;
        }
        rethrow;
      }
    }
    throw const TimeoutException();
  }

  @override
  Future<AuthResponseModel> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.register,
        data: {'full_name': displayName, 'email': email, 'password': password},
      );

      final data = response.data;
      if (data == null) {
        throw Exception('Invalid server response format.');
      }

      if (data.containsKey('error') && data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      return AuthResponseModel.fromJson(data);
    } on DioException catch (e) {
      if (e.error != null) {
        throw e.error!;
      }
      rethrow;
    }
  }

  @override
  Future<bool> forgotPassword({required String email}) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.forgotPassword,
        data: {'email': email},
      );

      final data = response.data;
      if (data == null) {
        throw Exception('Invalid server response format.');
      }

      if (data.containsKey('error') && data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      return data['success'] == true;
    } on DioException catch (e) {
      if (e.error != null) {
        throw e.error!;
      }
      rethrow;
    }
  }

  @override
  Future<String> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.verifyOtp,
        data: {'email': email, 'otp_code': otpCode},
      );

      final data = response.data;
      if (data == null) {
        throw Exception('Invalid server response format.');
      }

      if (data.containsKey('error') && data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      final token = (data['resetToken'] ?? data['reset_token'])?.toString().trim();
      if (data['success'] != true || token == null || token.isEmpty) {
        throw Exception('Invalid or expired verification code.');
      }

      return token;
    } on DioException catch (e) {
      if (e.error != null) {
        throw e.error!;
      }
      rethrow;
    }
  }

  @override
  Future<bool> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        ApiEndpoints.resetPassword,
        data: {
          'email': email,
          'reset_token': resetToken,
          'new_password': newPassword,
        },
      );

      final data = response.data;
      if (data == null) {
        throw Exception('Invalid server response format.');
      }

      if (data.containsKey('error') && data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      return data['success'] == true;
    } on DioException catch (e) {
      if (e.error != null) {
        throw e.error!;
      }
      rethrow;
    }
  }

  @override
  Future<void> logout({String? refreshToken}) async {
    await _apiClient.post<dynamic>(
      ApiEndpoints.logout,
      data: refreshToken != null ? {'refreshToken': refreshToken} : null,
    );
  }

  @override
  Future<UserModel> getCurrentUser() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.currentUser,
    );

    final data = response.data;
    if (data == null) {
      throw Exception('Invalid server response format.');
    }

    return UserModel.fromJson(data);
  }
}
