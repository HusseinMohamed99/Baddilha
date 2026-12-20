import 'package:google_sign_in/google_sign_in.dart';

/// Public Web OAuth client id, injected at build time only:
/// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` (identifier, not a
/// secret). Empty = Google sign-in/Drive not configured in this
/// build; callers fail honestly instead of pretending.
const String googleServerClientId =
    String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

bool _initialized = false;

/// google_sign_in v7 initialize() may run once per process; Drive
/// backup and social sign-in share this gate.
Future<void> ensureGoogleSignInInitialized() async {
  if (_initialized) return;
  await GoogleSignIn.instance.initialize(
    serverClientId: googleServerClientId.isEmpty ? null : googleServerClientId,
  );
  _initialized = true;
}
