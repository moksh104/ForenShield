import '../../../../core/network/api_client.dart';
import '../../../../models/auth_response_model.dart';
import '../../../../models/user_model.dart';
import '../../services/auth_service.dart';

/// Remote data source for authentication endpoints.
///
/// Uses [AuthService] for executing Dio REST API network calls.
class AuthRemoteDataSource {
  final AuthService _authService;

  AuthRemoteDataSource(ApiClient apiClient)
    : _authService = ApiAuthService(apiClient);

  /// Authenticates a user with [email] and [password].
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    return _authService.login(email: email, password: password);
  }

  /// Registers a new user with [email], [password], and [displayName].
  Future<AuthResponseModel> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    return _authService.register(
      email: email,
      password: password,
      displayName: displayName,
    );
  }

  /// Requests a password reset OTP via `POST /forgot_password.php`.
  Future<bool> forgotPassword({required String email}) async {
    return _authService.forgotPassword(email: email);
  }

  /// Verifies a 6-digit OTP via `POST /verify_otp.php`; returns one-time reset token.
  Future<String> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    return _authService.verifyOtp(email: email, otpCode: otpCode);
  }

  /// Completes password reset via `POST /reset_password.php`.
  Future<bool> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    return _authService.resetPassword(
      email: email,
      resetToken: resetToken,
      newPassword: newPassword,
    );
  }

  /// Invalidates the user session on the server.
  Future<void> logout({String? refreshToken}) async {
    await _authService.logout(refreshToken: refreshToken);
  }

  /// Retrieves the currently authenticated user profile.
  Future<UserModel> getCurrentUser() async {
    return _authService.getCurrentUser();
  }
}
