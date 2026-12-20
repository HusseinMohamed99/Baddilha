import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

/// Silent sign-in client — HIDDEN and DISABLED by default.
///
/// There is deliberately no button, label or mention of this in any
/// sign-in/sign-up/account screen. It only becomes usable when a
/// free verification server exists and its https URL is compiled in:
///
/// `--dart-define=PASSKEY_WORKER_URL=https://<worker-host>`
///
/// Until then [PasskeyClient.isEnabled] is false and every call
/// fails closed with [PasskeyFailureKind.disabled]. Firebase Auth
/// alone cannot verify WebAuthn assertions, so no client-only
/// shortcut is attempted. Server contract: docs/PASSKEY_SETUP.md.
const String passkeyWorkerUrl = String.fromEnvironment('PASSKEY_WORKER_URL');

enum PasskeyFailureKind {
  disabled,
  notSignedIn,
  cancelled,
  network,
  server,
  other
}

class PasskeyFailure implements Exception {
  const PasskeyFailure(this.kind);
  final PasskeyFailureKind kind;
  @override
  String toString() => 'PasskeyFailure($kind)';
}

/// One JSON POST to the verification server (seam for tests).
typedef PasskeyTransport = Future<Map<String, dynamic>> Function(
  Uri uri,
  Map<String, dynamic> body, {
  String? bearerToken,
});

/// Platform credential manager behind a seam for tests.
abstract interface class PasskeyPlatform {
  Future<RegisterResponseType> register(RegisterRequestType request);
  Future<AuthenticateResponseType> authenticate(
      AuthenticateRequestType request);
}

class DevicePasskeyPlatform implements PasskeyPlatform {
  DevicePasskeyPlatform([PasskeyAuthenticator? authenticator])
      : _authenticator = authenticator ?? PasskeyAuthenticator();
  final PasskeyAuthenticator _authenticator;

  @override
  Future<RegisterResponseType> register(RegisterRequestType request) =>
      _authenticator.register(request);

  @override
  Future<AuthenticateResponseType> authenticate(
          AuthenticateRequestType request) =>
      _authenticator.authenticate(request);
}

class PasskeyClient {
  PasskeyClient({
    String workerUrl = passkeyWorkerUrl,
    PasskeyTransport transport = httpPasskeyTransport,
    PasskeyPlatform? platform,
    Future<String?> Function()? idTokenProvider,
    Future<void> Function(String customToken)? customTokenSignIn,
    String? Function()? currentUid,
  })  : _workerUrl = workerUrl,
        _transport = transport,
        _platform = platform ?? DevicePasskeyPlatform(),
        _idTokenProvider = idTokenProvider ??
            (() =>
                FirebaseAuth.instance.currentUser?.getIdToken() ??
                Future<String?>.value(null)),
        _customTokenSignIn = customTokenSignIn ??
            ((token) async {
              await FirebaseAuth.instance.signInWithCustomToken(token);
            }),
        _currentUid =
            currentUid ?? (() => FirebaseAuth.instance.currentUser?.uid);

  final String _workerUrl;
  final PasskeyTransport _transport;
  final PasskeyPlatform _platform;
  final Future<String?> Function() _idTokenProvider;
  final Future<void> Function(String customToken) _customTokenSignIn;
  final String? Function() _currentUid;

  /// Enabled only for an https server: registration carries the
  /// Firebase ID token, which must never travel over plain http.
  bool get isEnabled {
    final uri = Uri.tryParse(_workerUrl);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  void _requireEnabled() {
    if (!isEnabled) {
      throw const PasskeyFailure(PasskeyFailureKind.disabled);
    }
  }

  /// Attaches a credential to the already signed-in account.
  Future<void> register() async {
    _requireEnabled();
    final idToken = await _idTokenProvider();
    if (idToken == null || idToken.isEmpty) {
      throw const PasskeyFailure(PasskeyFailureKind.notSignedIn);
    }
    final options = await _post('/passkey/register/options', const {},
        bearerToken: idToken);
    final RegisterResponseType response;
    try {
      response = await _platform
          .register(RegisterRequestType.fromJsonString(jsonEncode(options)));
    } catch (e) {
      throw _mapPlatformError(e);
    }
    await _post('/passkey/register/verify', response.toJson(),
        bearerToken: idToken);
  }

  /// Silent sign-in: discoverable credential → server verification →
  /// Firebase custom token → session. Returns the signed-in uid.
  Future<String> signInSilently() async {
    _requireEnabled();
    final options = await _post('/passkey/login/options', const {});
    final AuthenticateResponseType response;
    try {
      response = await _platform.authenticate(
          AuthenticateRequestType.fromJsonString(jsonEncode(options)));
    } catch (e) {
      throw _mapPlatformError(e);
    }
    final verified = await _post('/passkey/login/verify', response.toJson());
    final customToken = verified['customToken'];
    if (customToken is! String || customToken.isEmpty) {
      throw const PasskeyFailure(PasskeyFailureKind.server);
    }
    await _customTokenSignIn(customToken);
    final uid = _currentUid();
    if (uid == null) {
      // In tests the sign-in seam does not create a Firebase user;
      // the server-provided uid is the honest fallback.
      return verified['uid']?.toString() ?? '';
    }
    return uid;
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    String? bearerToken,
  }) async {
    try {
      return await _transport(Uri.parse('$_workerUrl$path'), body,
          bearerToken: bearerToken);
    } on PasskeyFailure {
      rethrow;
    } on SocketException {
      throw const PasskeyFailure(PasskeyFailureKind.network);
    } on TimeoutException {
      throw const PasskeyFailure(PasskeyFailureKind.network);
    }
  }

  PasskeyFailure _mapPlatformError(Object error) => switch (error) {
        PasskeyFailure failure => failure,
        PasskeyAuthCancelledException() =>
          const PasskeyFailure(PasskeyFailureKind.cancelled),
        _ => const PasskeyFailure(PasskeyFailureKind.other),
      };
}

/// Production transport over dart:io — four JSON POSTs do not
/// justify another HTTP package.
Future<Map<String, dynamic>> httpPasskeyTransport(
  Uri uri,
  Map<String, dynamic> body, {
  String? bearerToken,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.postUrl(uri);
    request.headers.contentType = ContentType.json;
    if (bearerToken != null) {
      request.headers
          .set(HttpHeaders.authorizationHeader, 'Bearer $bearerToken');
    }
    request.write(jsonEncode(body));
    final response = await request.close().timeout(const Duration(seconds: 30));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const PasskeyFailure(PasskeyFailureKind.server);
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw const PasskeyFailure(PasskeyFailureKind.server);
    }
    return decoded;
  } on PasskeyFailure {
    rethrow;
  } on SocketException {
    throw const PasskeyFailure(PasskeyFailureKind.network);
  } on TimeoutException {
    throw const PasskeyFailure(PasskeyFailureKind.network);
  } on FormatException {
    throw const PasskeyFailure(PasskeyFailureKind.server);
  } finally {
    client.close(force: true);
  }
}
