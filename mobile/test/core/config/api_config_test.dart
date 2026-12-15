import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forenshield/core/config/api_config.dart';
import 'package:forenshield/core/constants/api_endpoints.dart';
import 'package:forenshield/core/exceptions/app_exceptions.dart';
import 'package:forenshield/core/network/api_client.dart';
import 'package:forenshield/features/authentication/services/auth_service.dart';

class _FakeLoginClient implements ApiClient {
  int postCalls = 0;
  final List<Object> outcomes;

  _FakeLoginClient(this.outcomes);

  @override
  Future<Response<T>> post<T>(String path, {dynamic data}) async {
    final idx = postCalls++;
    final outcome = outcomes[idx];
    if (outcome is DioException) {
      throw outcome;
    }
    if (outcome is Exception) {
      throw outcome;
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: outcome as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ApiConfig baseUrl validation & normalization', () {
    test('strips trailing slashes from API_BASE_URL', () {
      expect(
        ApiConfig.resolveBaseUrl(
          definedUrl: 'https://forenshield-api.onrender.com///',
          isReleaseBuild: true,
        ),
        'https://forenshield-api.onrender.com',
      );
      expect(
        ApiConfig.resolveBaseUrl(
          dotenvUrl: 'https://forenshield-api.onrender.com/',
          isProdEnv: true,
          isReleaseBuild: false,
        ),
        'https://forenshield-api.onrender.com',
      );
    });

    test('fails loudly with StateError when API_BASE_URL is blank in production/release', () {
      expect(
        () => ApiConfig.resolveBaseUrl(
          definedUrl: '',
          dotenvUrl: '',
          isReleaseBuild: true,
          isProdEnv: false,
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => ApiConfig.resolveBaseUrl(
          definedUrl: '',
          dotenvUrl: '   ',
          isReleaseBuild: false,
          isProdEnv: true,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('ApiAuthService.login cold-start timeout retry', () {
    test('retries once on TimeoutException and succeeds on second attempt', () async {
      final client = _FakeLoginClient([
        DioException(
          requestOptions: RequestOptions(path: ApiEndpoints.login),
          type: DioExceptionType.receiveTimeout,
          error: const TimeoutException(),
        ),
        jsonDecode(
          jsonEncode({
            'accessToken': 'jwt_1',
            'refreshToken': 'ref_1',
            'user': {
              'id': '1',
              'email': 'analyst@forenshield.test',
              'displayName': 'Analyst',
            },
          }),
        ),
      ]);

      final service = ApiAuthService(client);
      final resp = await service.login(
        email: 'analyst@forenshield.test',
        password: 'Password!2026',
      );

      expect(client.postCalls, 2);
      expect(resp.accessToken, 'jwt_1');
    });

    test('does NOT retry on 401 UnauthorizedException', () async {
      final client = _FakeLoginClient([
        DioException(
          requestOptions: RequestOptions(path: ApiEndpoints.login),
          type: DioExceptionType.badResponse,
          error: const UnauthorizedException('Invalid credentials.'),
        ),
      ]);

      final service = ApiAuthService(client);

      await expectLater(
        service.login(email: 'analyst@forenshield.test', password: 'wrong'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(client.postCalls, 1);
    });
  });
}
