import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forenshield/core/constants/api_endpoints.dart';
import 'package:forenshield/core/network/interceptors/auth_interceptor.dart';
import 'package:forenshield/core/storage/storage_service.dart';
import 'package:forenshield/features/authentication/services/token_service.dart';

class _InMemoryStorageService implements StorageService {
  String? access;
  String? refresh;
  bool cleared = false;

  _InMemoryStorageService({this.access, this.refresh});

  @override
  Future<bool> saveAccessToken(String token) async {
    access = token;
    return true;
  }

  @override
  Future<String?> getAccessToken() async => access;

  @override
  Future<bool> saveRefreshToken(String token) async {
    refresh = token;
    return true;
  }

  @override
  Future<String?> getRefreshToken() async => refresh;

  @override
  Future<void> clearSession() async {
    cleared = true;
    access = null;
    refresh = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryTokenService extends TokenService {
  String? access;
  String? refresh;
  bool removed = false;

  _InMemoryTokenService({this.access, this.refresh});

  @override
  Future<void> saveToken(String token) async => access = token;

  @override
  Future<String?> getToken() async => access;

  @override
  Future<void> saveRefreshToken(String token) async => refresh = token;

  @override
  Future<String?> getRefreshToken() async => refresh;

  @override
  Future<void> removeToken() async {
    removed = true;
    access = null;
    refresh = null;
  }
}

typedef _AdapterHandler = ResponseBody Function(RequestOptions options);

class _FakeHttpAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;
  final List<RequestOptions> requests = [];

  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _CapturingErrorHandler extends ErrorInterceptorHandler {
  final _completer = Completer<void>();
  Response<dynamic>? resolvedResponse;
  DioException? nextError;
  DioException? rejectedError;

  Future<void> get done => _completer.future;

  @override
  void resolve(Response response) {
    resolvedResponse = response;
    if (!_completer.isCompleted) _completer.complete();
  }

  @override
  void next(DioException err) {
    nextError = err;
    if (!_completer.isCompleted) _completer.complete();
  }

  @override
  void reject(DioException err, [bool callFollowingErrorInterceptor = false]) {
    rejectedError = err;
    if (!_completer.isCompleted) _completer.complete();
  }
}

void main() {
  test('401 on /reset_password.php bypasses refresh and session expiration', () async {
    final storage = _InMemoryStorageService(access: 'old_acc', refresh: 'old_ref');
    final tokenService = _InMemoryTokenService(access: 'old_acc', refresh: 'old_ref');
    var expiredCalls = 0;

    final refreshAdapter = _FakeHttpAdapter((_) => _jsonResponse({'error': 'should not call'}, 500));
    final refreshDio = Dio()..httpClientAdapter = refreshAdapter;

    final interceptor = AuthInterceptor(
      storage,
      tokenService: tokenService,
      refreshDio: refreshDio,
      onSessionExpired: () => expiredCalls++,
    );

    final client = Dio(BaseOptions(baseUrl: 'https://example.test'));
    client.httpClientAdapter = _FakeHttpAdapter(
      (_) => _jsonResponse({'error': 'Invalid reset token.'}, 401),
    );
    client.interceptors.add(interceptor);

    await expectLater(
      client.post(ApiEndpoints.resetPassword, data: {'email': 'a@b.c'}),
      throwsA(isA<DioException>()),
    );

    expect(refreshAdapter.requests, isEmpty);
    expect(expiredCalls, 0);
    expect(tokenService.removed, isFalse);
    expect(storage.cleared, isFalse);
  });

  test('concurrent 401 race uses already-rotated token without duplicate refresh call', () async {
    final storage = _InMemoryStorageService(access: 'rotated_tok', refresh: 'ref_1');
    final tokenService = _InMemoryTokenService(access: 'rotated_tok', refresh: 'ref_1');
    var expiredCalls = 0;

    final refreshAdapter = _FakeHttpAdapter((_) => _jsonResponse({'error': 'should not refresh'}, 500));
    final retryAdapter = _FakeHttpAdapter((opts) {
      return _jsonResponse({'profile': 'ok', 'auth': opts.headers['Authorization']}, 200);
    });

    final interceptor = AuthInterceptor(
      storage,
      tokenService: tokenService,
      refreshDio: Dio()..httpClientAdapter = refreshAdapter,
      retryDio: Dio()..httpClientAdapter = retryAdapter,
      onSessionExpired: () => expiredCalls++,
    );

    final reqOpts = RequestOptions(
      path: ApiEndpoints.profile,
      method: 'GET',
      headers: {'Authorization': 'Bearer stale_tok'},
    );
    final dioErr = DioException(
      requestOptions: reqOpts,
      response: Response(requestOptions: reqOpts, statusCode: 401),
      type: DioExceptionType.badResponse,
    );

    final handler = _CapturingErrorHandler();
    interceptor.onError(dioErr, handler);
    await handler.done;

    expect(refreshAdapter.requests, isEmpty);
    expect(retryAdapter.requests.length, 1);
    expect(retryAdapter.requests.first.headers['Authorization'], 'Bearer rotated_tok');
    expect(handler.resolvedResponse?.statusCode, 200);
    expect(expiredCalls, 0);
  });

  test('401 on protected endpoint refreshes token once and retries request', () async {
    final storage = _InMemoryStorageService(access: 'expired_tok', refresh: 'valid_ref');
    final tokenService = _InMemoryTokenService(access: 'expired_tok', refresh: 'valid_ref');
    var expiredCalls = 0;

    final refreshAdapter = _FakeHttpAdapter(
      (_) => _jsonResponse({'accessToken': 'fresh_tok'}, 200),
    );
    final retryAdapter = _FakeHttpAdapter(
      (_) => _jsonResponse({'name': 'Analyst'}, 200),
    );

    final interceptor = AuthInterceptor(
      storage,
      tokenService: tokenService,
      refreshDio: Dio()..httpClientAdapter = refreshAdapter,
      retryDio: Dio()..httpClientAdapter = retryAdapter,
      onSessionExpired: () => expiredCalls++,
    );

    final reqOpts = RequestOptions(
      path: ApiEndpoints.currentUser,
      method: 'GET',
      headers: {'Authorization': 'Bearer expired_tok'},
    );
    final dioErr = DioException(
      requestOptions: reqOpts,
      response: Response(requestOptions: reqOpts, statusCode: 401),
      type: DioExceptionType.badResponse,
    );

    final handler = _CapturingErrorHandler();
    interceptor.onError(dioErr, handler);
    await handler.done;

    expect(refreshAdapter.requests.length, 1);
    expect(tokenService.access, 'fresh_tok');
    expect(storage.access, 'fresh_tok');
    expect(handler.resolvedResponse?.statusCode, 200);
    expect(expiredCalls, 0);
  });

  test('401 retry on FormData multipart rejects cleanly without double-finalizing stream', () async {
    final storage = _InMemoryStorageService(access: 'rotated_tok', refresh: 'ref_1');
    final tokenService = _InMemoryTokenService(access: 'rotated_tok', refresh: 'ref_1');
    final retryAdapter = _FakeHttpAdapter((_) => _jsonResponse({'ok': true}, 200));

    final interceptor = AuthInterceptor(
      storage,
      tokenService: tokenService,
      retryDio: Dio()..httpClientAdapter = retryAdapter,
    );

    final reqOpts = RequestOptions(
      path: ApiEndpoints.uploadImage,
      method: 'POST',
      data: FormData.fromMap({'folder': 'avatars'}),
      headers: {'Authorization': 'Bearer stale_tok'},
    );
    final dioErr = DioException(
      requestOptions: reqOpts,
      response: Response(requestOptions: reqOpts, statusCode: 401),
      type: DioExceptionType.badResponse,
    );

    final handler = _CapturingErrorHandler();
    interceptor.onError(dioErr, handler);
    await handler.done;

    expect(retryAdapter.requests, isEmpty);
    expect(handler.rejectedError, isNotNull);
  });

  test('refresh throwing connectionTimeout keeps tokens and does not fire onSessionExpired', () async {
    final storage = _InMemoryStorageService(access: 'expired_tok', refresh: 'valid_ref');
    final tokenService = _InMemoryTokenService(access: 'expired_tok', refresh: 'valid_ref');
    var expiredCalls = 0;

    final refreshDio = Dio();
    refreshDio.httpClientAdapter = _FakeHttpAdapter((opts) {
      throw DioException(
        requestOptions: opts,
        type: DioExceptionType.connectionTimeout,
        message: 'Connection timed out',
      );
    });

    final interceptor = AuthInterceptor(
      storage,
      tokenService: tokenService,
      refreshDio: refreshDio,
      onSessionExpired: () => expiredCalls++,
    );

    final reqOpts = RequestOptions(
      path: ApiEndpoints.profile,
      method: 'GET',
      headers: {'Authorization': 'Bearer expired_tok'},
    );
    final dioErr = DioException(
      requestOptions: reqOpts,
      response: Response(requestOptions: reqOpts, statusCode: 401),
      type: DioExceptionType.badResponse,
    );

    final handler = _CapturingErrorHandler();
    interceptor.onError(dioErr, handler);
    await handler.done;

    expect(expiredCalls, 0);
    expect(tokenService.removed, isFalse);
    expect(storage.cleared, isFalse);
    expect(tokenService.refresh, 'valid_ref');
    expect(storage.refresh, 'valid_ref');
    expect(handler.nextError, same(dioErr));
  });

  test('refresh returning HTTP 401 clears tokens and fires onSessionExpired', () async {
    final storage = _InMemoryStorageService(access: 'expired_tok', refresh: 'revoked_ref');
    final tokenService = _InMemoryTokenService(access: 'expired_tok', refresh: 'revoked_ref');
    var expiredCalls = 0;

    final refreshDio = Dio();
    refreshDio.httpClientAdapter = _FakeHttpAdapter(
      (_) => _jsonResponse({'error': 'Invalid refresh token.'}, 401),
    );

    final interceptor = AuthInterceptor(
      storage,
      tokenService: tokenService,
      refreshDio: refreshDio,
      onSessionExpired: () => expiredCalls++,
    );

    final reqOpts = RequestOptions(
      path: ApiEndpoints.profile,
      method: 'GET',
      headers: {'Authorization': 'Bearer expired_tok'},
    );
    final dioErr = DioException(
      requestOptions: reqOpts,
      response: Response(requestOptions: reqOpts, statusCode: 401),
      type: DioExceptionType.badResponse,
    );

    final handler = _CapturingErrorHandler();
    interceptor.onError(dioErr, handler);
    await handler.done;

    expect(expiredCalls, 1);
    expect(tokenService.removed, isTrue);
    expect(storage.cleared, isTrue);
    expect(handler.nextError, same(dioErr));
  });
}
