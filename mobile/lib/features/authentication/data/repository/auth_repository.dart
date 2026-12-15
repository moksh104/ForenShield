import '../../../../core/utils/result.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../models/auth_response_model.dart';
import '../../../../models/user_model.dart';
import '../datasource/auth_remote_data_source.dart';

/// Abstract contract interface for authentication-related operations.
abstract class AuthRepository {
  /// Authenticates a user with [email] and [password].
  Future<Result<AuthResponseModel>> login({
    required String email,
    required String password,
  });

  /// Registers a new user with [email], [password], and [displayName].
  Future<Result<AuthResponseModel>> register({
    required String email,
    required String password,
    required String displayName,
  });

  /// Requests a password reset OTP code.
  Future<Result<bool>> forgotPassword({required String email});

  /// Verifies a 6-digit OTP code; returns a one-time password-reset token.
  Future<Result<String>> verifyOtp({
    required String email,
    required String otpCode,
  });

  /// Resets the user's password after OTP verification.
  Future<Result<bool>> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  });

  /// Invalidates the current user session.
  Future<Result<void>> logout({String? refreshToken});

  /// Retrieves the currently authenticated user's profile.
  Future<Result<UserModel>> getCurrentUser();
}

/// Remote REST implementation of [AuthRepository].
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  /// Creates a new [AuthRepositoryImpl] with the given [_remoteDataSource].
  AuthRepositoryImpl(this._remoteDataSource);

  @override
  Future<Result<AuthResponseModel>> login({
    required String email,
    required String password,
  }) async {
    return _execute(
      () => _remoteDataSource.login(email: email, password: password),
    );
  }

  @override
  Future<Result<AuthResponseModel>> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    return _execute(
      () => _remoteDataSource.register(
        email: email,
        password: password,
        displayName: displayName,
      ),
    );
  }

  @override
  Future<Result<bool>> forgotPassword({required String email}) async {
    return _execute(() => _remoteDataSource.forgotPassword(email: email));
  }

  @override
  Future<Result<String>> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    return _execute(() async {
      final token = await _remoteDataSource.verifyOtp(
        email: email,
        otpCode: otpCode,
      );
      if (token.trim().isEmpty) {
        throw const ApiException('Invalid or expired verification code.');
      }
      return token.trim();
    });
  }

  @override
  Future<Result<bool>> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    return _execute(
      () => _remoteDataSource.resetPassword(
        email: email,
        resetToken: resetToken,
        newPassword: newPassword,
      ),
    );
  }

  @override
  Future<Result<void>> logout({String? refreshToken}) async {
    return _execute(() async {
      await _remoteDataSource.logout(refreshToken: refreshToken);
    });
  }

  @override
  Future<Result<UserModel>> getCurrentUser() async {
    return _execute(() => _remoteDataSource.getCurrentUser());
  }

  // ── Private Helpers ─────────────────────────────────────────────────────────

  Future<Result<T>> _execute<T>(Future<T> Function() action) async {
    try {
      final result = await action();
      return Success(result);
    } on AppException catch (e) {
      return Failure(e);
    } catch (e) {
      return Failure(ApiException('An unexpected error occurred: $e'));
    }
  }
}
