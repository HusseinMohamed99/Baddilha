import 'dart:async';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:http/http.dart' as http;

/// The only Drive scope Baddilha ever requests: the hidden per-app
/// folder in the user's own Drive. The app cannot see or touch any
/// other Drive file.
const String driveAppDataScope =
    'https://www.googleapis.com/auth/drive.appdata';

/// Public Web OAuth client id, injected at build time only:
/// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. It is an identifier,
/// not a secret; empty means "not configured yet" and Drive actions
/// fail honestly with [DriveBackupError.notConfigured] instead of
/// pretending to work. See docs/BACKUP_SETUP.md.
const String _serverClientId =
    String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

enum DriveBackupError {
  notConfigured,
  cancelled,
  needsSignIn,
  network,
  unknown
}

class DriveBackupException implements Exception {
  const DriveBackupException(this.error);
  final DriveBackupError error;
  @override
  String toString() => 'DriveBackupException($error)';
}

class DriveBackupFile {
  const DriveBackupFile({
    required this.id,
    required this.name,
    required this.modifiedAt,
    required this.sizeBytes,
  });
  final String id;
  final String name;
  final DateTime modifiedAt;
  final int sizeBytes;
}

/// Google Drive (appDataFolder only) backup transport.
///
/// Sign-in/consent comes from google_sign_in; the access token is
/// handed to googleapis through a googleapis_auth authenticated
/// client. The token is never stored or logged by the app.
class DriveBackupService {
  DriveBackupService({http.Client Function()? httpClientFactory})
      : _httpClientFactory = httpClientFactory ?? http.Client.new;

  final http.Client Function() _httpClientFactory;
  bool _initialized = false;
  GoogleSignInAccount? _account;

  static bool get isConfigured => _serverClientId.isNotEmpty;

  Future<void> _initialize() async {
    if (!isConfigured) {
      throw const DriveBackupException(DriveBackupError.notConfigured);
    }
    if (_initialized) return;
    try {
      await GoogleSignIn.instance.initialize(serverClientId: _serverClientId);
      _initialized = true;
    } catch (e) {
      throw DriveBackupException(mapGoogleSignInError(e));
    }
  }

  /// Interactive sign-in + appData consent; returns the email.
  Future<String> signIn() async {
    await _initialize();
    try {
      final account = _account ?? await GoogleSignIn.instance.authenticate();
      _account = account;
      await account.authorizationClient.authorizeScopes([driveAppDataScope]);
      return account.email;
    } catch (e) {
      throw DriveBackupException(mapGoogleSignInError(e));
    }
  }

  Future<String?> currentEmail() async {
    await _initialize();
    try {
      _account ??=
          await GoogleSignIn.instance.attemptLightweightAuthentication();
    } catch (e) {
      throw DriveBackupException(mapGoogleSignInError(e));
    }
    return _account?.email;
  }

  Future<drive.DriveApi> _api({required bool interactive}) async {
    await _initialize();
    GoogleSignInAccount? account = _account;
    if (account == null) {
      try {
        account =
            await GoogleSignIn.instance.attemptLightweightAuthentication();
      } catch (e) {
        throw DriveBackupException(mapGoogleSignInError(e));
      }
      _account = account;
    }
    if (account == null) {
      throw const DriveBackupException(DriveBackupError.needsSignIn);
    }
    Map<String, String>? headers;
    try {
      headers = await account.authorizationClient.authorizationHeaders(
        [driveAppDataScope],
        promptIfNecessary: interactive,
      );
    } catch (e) {
      throw DriveBackupException(mapGoogleSignInError(e));
    }
    final authorization = headers?['Authorization'] ?? '';
    if (!authorization.startsWith('Bearer ')) {
      throw const DriveBackupException(DriveBackupError.needsSignIn);
    }
    final credentials = auth.AccessCredentials(
      auth.AccessToken(
        'Bearer',
        authorization.substring('Bearer '.length),
        DateTime.now().toUtc().add(const Duration(minutes: 50)),
      ),
      null,
      const [driveAppDataScope],
    );
    return drive.DriveApi(
      auth.authenticatedClient(_httpClientFactory(), credentials),
    );
  }

  Future<DriveBackupFile> upload(
    String name,
    List<int> bytes, {
    bool interactive = true,
  }) async {
    final api = await _api(interactive: interactive);
    try {
      final created = await api.files.create(
        drive.File(name: name, parents: ['appDataFolder']),
        uploadMedia: drive.Media(
          Stream.value(bytes),
          bytes.length,
          contentType: 'application/json',
        ),
        $fields: 'id,name,modifiedTime,size',
      );
      return _map(created);
    } catch (e) {
      throw DriveBackupException(mapDriveApiError(e));
    }
  }

  Future<List<DriveBackupFile>> list() async {
    final api = await _api(interactive: false);
    try {
      final result = await api.files.list(
        spaces: 'appDataFolder',
        orderBy: 'modifiedTime desc',
        pageSize: 20,
        $fields: 'files(id,name,modifiedTime,size)',
      );
      return [
        for (final f in result.files ?? const <drive.File>[])
          if (f.id != null) _map(f),
      ];
    } catch (e) {
      throw DriveBackupException(mapDriveApiError(e));
    }
  }

  Future<Uint8List> download(String fileId) async {
    final api = await _api(interactive: false);
    try {
      final media = await api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;
      final builder = BytesBuilder(copy: false);
      await for (final chunk in media.stream) {
        builder.add(chunk);
        if (builder.length > 2 * 1024 * 1024) {
          throw const DriveBackupException(DriveBackupError.unknown);
        }
      }
      return builder.takeBytes();
    } on DriveBackupException {
      rethrow;
    } catch (e) {
      throw DriveBackupException(mapDriveApiError(e));
    }
  }

  DriveBackupFile _map(drive.File f) => DriveBackupFile(
        id: f.id ?? '',
        name: f.name ?? '',
        modifiedAt: f.modifiedTime ?? DateTime.fromMillisecondsSinceEpoch(0),
        sizeBytes: int.tryParse(f.size ?? '') ?? 0,
      );
}

/// Pure error mapping, unit-tested: OAuth misconfiguration must
/// surface as setup-needed, never as a crash or a fake success.
DriveBackupError mapGoogleSignInError(Object error) {
  if (error is GoogleSignInException) {
    return switch (error.code) {
      GoogleSignInExceptionCode.canceled => DriveBackupError.cancelled,
      GoogleSignInExceptionCode.clientConfigurationError ||
      GoogleSignInExceptionCode.providerConfigurationError =>
        DriveBackupError.notConfigured,
      GoogleSignInExceptionCode.uiUnavailable => DriveBackupError.needsSignIn,
      _ => DriveBackupError.unknown,
    };
  }
  final text = error.toString();
  if (text.contains('DEVELOPER_ERROR') || text.contains('12500')) {
    return DriveBackupError.notConfigured;
  }
  if (text.contains('NETWORK_ERROR') || text.contains('SocketException')) {
    return DriveBackupError.network;
  }
  return DriveBackupError.unknown;
}

DriveBackupError mapDriveApiError(Object error) {
  if (error is drive.DetailedApiRequestError) {
    final status = error.status ?? 0;
    if (status == 401 || status == 403) return DriveBackupError.needsSignIn;
    if (status >= 500) return DriveBackupError.network;
    return DriveBackupError.unknown;
  }
  if (error is TimeoutException || error is http.ClientException) {
    return DriveBackupError.network;
  }
  return DriveBackupError.unknown;
}
