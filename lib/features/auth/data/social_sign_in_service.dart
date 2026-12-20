import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:swap_me/core/auth/google_sign_in_bootstrap.dart';
import 'package:swap_me/core/helpers/constants/app_constants.dart';
import 'package:swap_me/features/auth/data/model/user_model.dart';

/// Apple sign-in is in code but HIDDEN and disabled until an Apple
/// Developer account exists (Sign in with Apple capability + service
/// id). Flip only with that account and a real-device trial.
const bool appleSignInEnabled = false;

enum SocialSignInError {
  notConfigured,
  cancelled,
  accountConflict,
  alreadyLinkedElsewhere,
  failed,
}

class SocialSignInException implements Exception {
  const SocialSignInException(this.error);
  final SocialSignInError error;
  @override
  String toString() => 'SocialSignInException($error)';
}

/// Splits a provider display name into first/last for the profile
/// document; honest empty last name for single-word names.
({String firstName, String lastName}) splitDisplayName(String? displayName) {
  final parts = (displayName ?? '').trim().split(RegExp(r'\s+'))
    ..removeWhere((p) => p.isEmpty);
  if (parts.isEmpty) return (firstName: '', lastName: '');
  if (parts.length == 1) return (firstName: parts.first, lastName: '');
  return (firstName: parts.first, lastName: parts.sublist(1).join(' '));
}

/// Maps Firebase auth failures to honest social errors. Pure and
/// unit-tested: same-email/different-method must never look like a
/// generic failure or silently create a second account.
SocialSignInError mapSocialAuthErrorCode(String code) => switch (code) {
      'account-exists-with-different-credential' =>
        SocialSignInError.accountConflict,
      'credential-already-in-use' ||
      'provider-already-linked' =>
        SocialSignInError.alreadyLinkedElsewhere,
      _ => SocialSignInError.failed,
    };

/// Google/Apple sign-in through Firebase Auth.
///
/// First social sign-in creates the Firestore profile document
/// (`users/{uid}`) from the provider identity; returning users keep
/// their existing document untouched. Same-email conflicts surface
/// as [SocialSignInError.accountConflict] with guidance to sign in
/// with the original method and link from the account screen —
/// accounts are never silently merged or duplicated.
class SocialSignInService {
  SocialSignInService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static bool get googleConfigured => googleServerClientId.isNotEmpty;

  Future<AuthCredential> _googleCredential() async {
    if (!googleConfigured) {
      throw const SocialSignInException(SocialSignInError.notConfigured);
    }
    try {
      await ensureGoogleSignInInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const SocialSignInException(SocialSignInError.failed);
      }
      return GoogleAuthProvider.credential(idToken: idToken);
    } on SocialSignInException {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw SocialSignInException(switch (e.code) {
        GoogleSignInExceptionCode.canceled => SocialSignInError.cancelled,
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          SocialSignInError.notConfigured,
        _ => SocialSignInError.failed,
      });
    }
  }

  Future<AuthCredential> _appleCredential() async {
    if (!appleSignInEnabled) {
      throw const SocialSignInException(SocialSignInError.notConfigured);
    }
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      return OAuthProvider('apple.com').credential(
        idToken: credential.identityToken,
        accessToken: credential.authorizationCode,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      throw SocialSignInException(
        e.code == AuthorizationErrorCode.canceled
            ? SocialSignInError.cancelled
            : SocialSignInError.failed,
      );
    }
  }

  Future<String> _signInWith(AuthCredential credential) async {
    final UserCredential result;
    try {
      result = await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw SocialSignInException(mapSocialAuthErrorCode(e.code));
    }
    final user = result.user;
    if (user == null) {
      throw const SocialSignInException(SocialSignInError.failed);
    }
    await ensureProfileDocument(user);
    return user.uid;
  }

  Future<String> signInWithGoogle() async =>
      _signInWith(await _googleCredential());

  Future<String> signInWithApple() async =>
      _signInWith(await _appleCredential());

  /// Links Google to the currently signed-in account (the honest
  /// path after a same-email conflict).
  Future<void> linkGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const SocialSignInException(SocialSignInError.failed);
    }
    try {
      await user.linkWithCredential(await _googleCredential());
    } on FirebaseAuthException catch (e) {
      throw SocialSignInException(mapSocialAuthErrorCode(e.code));
    }
  }

  /// Creates `users/{uid}` on first social sign-in only.
  Future<void> ensureProfileDocument(User user) async {
    final ref =
        _firestore.collection(AppConstants.usersCollection).doc(user.uid);
    final snapshot = await ref.get();
    if (snapshot.exists) return;
    final name = splitDisplayName(user.displayName);
    final model = UserModel(
      uId: user.uid,
      firstName: name.firstName,
      lastName: name.lastName,
      email: user.email ?? '',
      image: user.photoURL ?? '',
      phone: '',
      isEmailVerified: user.emailVerified,
    );
    await ref.set(model.toFireStore());
  }
}
