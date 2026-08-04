// pubspec.yaml: dio, cookie_jar, dio_cookie_manager, path_provider
import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'access_token_storage.dart';

enum LoginStatus { loggedIn, loggedOut, loggedInButUnverified }

enum RegisterStatus {
  success,
  userAlreadyExists,
  emailAlreadyExists,
  unknownError,
}

// Flutter + HTTP-only cookie authentication example
//
// pubspec.yaml dependencies:
//   dio: ^5.4.0
//   cookie_jar: ^4.0.8
//   dio_cookie_manager: ^3.1.1
//   path_provider: ^2.1.1
//
// Backend requirements (see passport-auth.controller.ts / auth.service.ts):
//   POST /auth/register      { username, email, password } -> 201
//   POST /auth/activate      { email, code }                -> 200
//   POST /auth/resend-code   { email }                      -> 200
//   POST /auth/login         { username, password }         -> Set-Cookie: refreshToken
//   POST /auth/refresh       (cookie)                       -> new accessToken
//   POST /auth/logout                                        -> clears cookie
//   GET  /auth/me            (bearer/cookie)                -> current user

/// Thrown whenever a request fails because the user has no valid session,
/// or when the backend rejects input with a message we want to surface.
class AuthException implements Exception {
  final String message;
  AuthException([this.message = 'Not authenticated']);
  @override
  String toString() => message;
}

/// Singleton API client. Call [init] once at app startup (e.g. in main()
/// before runApp, or in a splash screen) before making any requests.
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;
  bool _initialized = false;
  String? _accessToken;
  final AccessTokenStorage _tokenStorage = AccessTokenStorage();

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: 'http://10.0.2.2:3000',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ),
    );
  }

  Future<void> init() async {
    if (_initialized) return;

    if (!kIsWeb) {
      final dir = await getApplicationDocumentsDirectory();
      final cookieJar = PersistCookieJar(
        ignoreExpires: true,
        storage: FileStorage('${dir.path}/.cookies/'),
      );
      dio.interceptors.add(CookieManager(cookieJar));
    }

    final storedToken = _tokenStorage.readAccessToken();
    if (storedToken != null && storedToken.isNotEmpty) {
      setAccessToken(storedToken);
    }

    _initialized = true;
  }

  String? get accessToken => _accessToken;

  void setAccessToken(String? token) {
    _accessToken = token;
    _tokenStorage.writeAccessToken(token);

    if (token == null || token.isEmpty) {
      dio.options.headers.remove('Authorization');
      return;
    }

    dio.options.headers['Authorization'] = 'Bearer $token';
  }
}

/// ---------------------------------------------------------------------
/// AUTH SERVICE
/// ---------------------------------------------------------------------

class AuthService {
  final Dio _dio = ApiClient().dio;

  /// Helper to pull a readable message out of a DioException, whether the
  /// backend sent `{ message: "..." }` (Nest's default exception shape) or
  /// just a status line.
  String _extractMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    if (data is Map && data['message'] is List && data['message'].isNotEmpty) {
      return data['message'].first.toString();
    }
    return e.response?.statusMessage ?? fallback;
  }

  // ---------------------------------------------------------------------
  // 1. LOGIN
  // ---------------------------------------------------------------------
  /// Calls the login endpoint. The backend responds with
  /// `Set-Cookie: refreshToken=...; HttpOnly; SameSite=Strict`
  /// which dio's CookieManager stores automatically — you never touch the
  /// cookie value directly.
  Future<LoginStatus> login(String username, String password) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'username': username, 'password': password},
      );

      final data = response.data;
      if (data is Map && data['accessToken'] is String) {
        ApiClient().setAccessToken(data['accessToken'] as String);
      }

      return LoginStatus.loggedIn;
    } on DioException catch (e) {
      final msg = _extractMessage(e, '');
      if (msg.toLowerCase().contains('not activated') ||
          msg.toLowerCase().contains('unverified')) {
        return LoginStatus.loggedInButUnverified;
      }
      return LoginStatus.loggedOut;
    }
  }

  // ---------------------------------------------------------------------
  // 2. REGISTER
  // ---------------------------------------------------------------------
  /// Matches the backend's RegisterDto: { username, email, password }.
  Future<RegisterStatus> register(
    String username,
    String email,
    String password,
  ) async {
    try {
      await _dio.post(
        '/auth/register',
        data: {'email': email, 'username': username, 'password': password},
      );
      return RegisterStatus.success;
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final msg = _extractMessage(e, '').toLowerCase();
        if (msg.contains('username')) {
          return RegisterStatus.userAlreadyExists;
        } else if (msg.contains('email')) {
          return RegisterStatus.emailAlreadyExists;
        }
      }
      return RegisterStatus.unknownError;
    }
  }

  // ---------------------------------------------------------------------
  // 3. VERIFY (activate account)
  // ---------------------------------------------------------------------
  /// Backend route is POST /auth/activate with ActivateDto { email, code }.
  Future<void> verifyEmail(String code, String email) async {
    try {
      await _dio.post('/auth/activate', data: {'email': email, 'code': code});
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw AuthException(_extractMessage(e, 'Invalid verification code'));
      }
      if (e.response?.statusCode == 404) {
        throw AuthException(_extractMessage(e, 'User not found'));
      }
      if (e.response?.statusCode == 409) {
        throw AuthException(_extractMessage(e, 'Account is already activated'));
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------
  // 4. RESEND VERIFICATION CODE
  // ---------------------------------------------------------------------
  /// Backend route is POST /auth/resend-code with ResendCodeDto { email }.
  Future<void> resendVerificationEmail(String email) async {
    try {
      await _dio.post('/auth/resend-code', data: {'email': email});
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw AuthException(_extractMessage(e, 'User not found'));
      }
      if (e.response?.statusCode == 409) {
        throw AuthException(_extractMessage(e, 'Account is already activated'));
      }
      rethrow;
    }
  }

  Future<void> refreshSession() async {
    try {
      final response = await _dio.post('/auth/refresh');
      final data = response.data;
      if (data is Map && data['accessToken'] is String) {
        ApiClient().setAccessToken(data['accessToken'] as String);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        ApiClient().setAccessToken(null);
        throw AuthException('Session expired, please log in again');
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    // Ask the backend to invalidate the session AND clear the cookie
    // (server should respond with an expired Set-Cookie header).
    await _dio.post('/auth/logout');
    ApiClient().setAccessToken(null);
  }

  /// Pings a lightweight "who am I" endpoint that requires a valid session.
  /// Use this on app start to decide whether to show the login screen or
  /// go straight to the home screen.
  Future<LoginStatus> getLoginStatus() async {
    try {
      await authedApiCall<Response>(
        (dio) => dio.get('/auth/me'),
        (response) => response,
      );
      return LoginStatus.loggedIn;
    } on AuthException {
      return LoginStatus.loggedOut;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        final msg = _extractMessage(e, '').toLowerCase();
        if (msg.contains('unverified') || msg.contains('not activated')) {
          return LoginStatus.loggedInButUnverified;
        }
        return LoginStatus.loggedOut;
      }
      rethrow; // network error, 500, etc. — don't silently treat as "logged out"
    }
  }
}

/// ---------------------------------------------------------------------
/// GENERIC "MAKE SURE USER IS LOGGED IN" WRAPPER
/// ---------------------------------------------------------------------
///
/// Wrap any authenticated API call with this. It runs the request, and if
/// the backend responds 401 (session missing/expired), it throws
/// AuthException so calling code can redirect to the login screen in one
/// place instead of checking status codes everywhere.
Future<T> authenticatedRequest<T>(
  Future<Response> Function(Dio dio) request,
  T Function(Response response) onSuccess,
) async {
  return authedApiCall(request, onSuccess);
}

Future<T> authedApiCall<T>(
  Future<Response> Function(Dio dio) request,
  T Function(Response response) onSuccess,
) async {
  final dio = ApiClient().dio;

  final accessToken = ApiClient().accessToken;
  if (accessToken != null && accessToken.isNotEmpty) {
    dio.options.headers['Authorization'] = 'Bearer $accessToken';
  } else {
    dio.options.headers.remove('Authorization');
  }

  try {
    final response = await request(dio);
    return onSuccess(response);
  } on DioException catch (e) {
    if (e.response?.statusCode != 401) rethrow;

    try {
      await AuthService().refreshSession();
      final retryToken = ApiClient().accessToken;
      if (retryToken != null && retryToken.isNotEmpty) {
        dio.options.headers['Authorization'] = 'Bearer $retryToken';
      }

      final retryResponse = await request(dio);
      return onSuccess(retryResponse);
    } on AuthException {
      throw AuthException('Not authenticated');
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode == 401) {
        throw AuthException('Not authenticated');
      }
      rethrow;
    }
  }
}
