import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:passkeys/types.dart';
import 'package:swap_me/features/auth/data/passkey_client.dart';

class _FakePlatform implements PasskeyPlatform {
  @override
  Future<RegisterResponseType> register(RegisterRequestType request) async =>
      RegisterResponseType(
        id: 'cred1',
        rawId: 'cred1',
        clientDataJSON: 'x',
        attestationObject: 'y',
        transports: const [],
      );

  @override
  Future<AuthenticateResponseType> authenticate(
          AuthenticateRequestType request) async =>
      AuthenticateResponseType(
        id: 'cred1',
        rawId: 'cred1',
        clientDataJSON: 'x',
        authenticatorData: 'y',
        signature: 'z',
        userHandle: 'uid1',
      );
}

void main() {
  group('هدف: الدخول الصامت مخفي ومقفل لحد خادم تحقق مجاني', () {
    test('من غير عنوان خادم العميل مقفل وكل محاولة بتترفض بصراحة', () async {
      final client = PasskeyClient(
        workerUrl: '',
        platform: _FakePlatform(),
        idTokenProvider: () async => 'token',
        customTokenSignIn: (_) async {},
      );
      expect(client.isEnabled, isFalse);
      await expectLater(
        client.register(),
        throwsA(isA<PasskeyFailure>()
            .having((e) => e.kind, 'kind', PasskeyFailureKind.disabled)),
      );
      await expectLater(
        client.signInSilently(),
        throwsA(isA<PasskeyFailure>()
            .having((e) => e.kind, 'kind', PasskeyFailureKind.disabled)),
      );
    });

    test('عنوان http غير آمن بيعتبر مقفل مش شغال', () {
      final client = PasskeyClient(
        workerUrl: 'http://example.com',
        platform: _FakePlatform(),
      );
      expect(client.isEnabled, isFalse);
    });

    test('مع خادم https الدخول الصامت بيبدّل التوكن بجلسة', () async {
      String? exchanged;
      final calls = <String>[];
      final client = PasskeyClient(
        workerUrl: 'https://worker.example.com',
        platform: _FakePlatform(),
        transport: (uri, body, {bearerToken}) async {
          calls.add(uri.path);
          if (uri.path.endsWith('/options')) {
            return {
              'challenge': 'abc',
              'rpId': 'example.com',
              'timeout': 60000,
              'userVerification': 'preferred',
            };
          }
          return {'customToken': 'ct-1', 'uid': 'uid1'};
        },
        idTokenProvider: () async => 'id-token',
        customTokenSignIn: (token) async => exchanged = token,
        currentUid: () => null,
      );
      expect(client.isEnabled, isTrue);
      final uid = await client.signInSilently();
      expect(uid, 'uid1');
      expect(exchanged, 'ct-1');
      expect(calls, ['/passkey/login/options', '/passkey/login/verify']);
    });

    test('التسجيل من غير جلسة بيترفض، وعطل الشبكة بيتصنف صح', () async {
      final signedOut = PasskeyClient(
        workerUrl: 'https://worker.example.com',
        platform: _FakePlatform(),
        transport: (uri, body, {bearerToken}) async => {},
        idTokenProvider: () async => null,
      );
      await expectLater(
        signedOut.register(),
        throwsA(isA<PasskeyFailure>()
            .having((e) => e.kind, 'kind', PasskeyFailureKind.notSignedIn)),
      );

      final offline = PasskeyClient(
        workerUrl: 'https://worker.example.com',
        platform: _FakePlatform(),
        transport: (uri, body, {bearerToken}) async =>
            throw const SocketException('offline'),
        idTokenProvider: () async => 'id-token',
      );
      await expectLater(
        offline.signInSilently(),
        throwsA(isA<PasskeyFailure>()
            .having((e) => e.kind, 'kind', PasskeyFailureKind.network)),
      );
    });

    test('مفيش أي كلام عن الدخول الصامت في شاشات الدخول', () {
      for (final path in [
        'lib/features/auth/presentation/views/sign_in_view.dart',
        'lib/features/auth/presentation/views/sign_up_view.dart',
        'lib/features/profile/presentation/views/profile_view.dart',
      ]) {
        final source = File(path).readAsStringSync().toLowerCase();
        expect(source, isNot(contains('passkey')), reason: path);
      }
    });
  });
}
