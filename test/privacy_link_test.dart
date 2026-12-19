import 'package:flutter_test/flutter_test.dart';
import 'package:swap_me/core/helpers/open_external_link.dart';

void main() {
  group('رابط سياسة الخصوصية', () {
    test('الرابط هو صفحة الخصوصية الرسمية لبدّلها', () {
      expect(
        privacyPolicyUrl,
        'https://husseinmohamed99.github.io/Baddilha/privacy/',
      );
    });

    test('الضغط يفتح الصفحة في المتصفح فعليًا', () async {
      Uri? opened;
      final ok = await openExternalLink(
        privacyPolicyUrl,
        launcher: (uri) async {
          opened = uri;
          return true;
        },
      );
      expect(ok, isTrue);
      expect(opened.toString(), privacyPolicyUrl);
    });

    test('لو المتصفح رفض الفتح نرجع للنسخ الاحتياطي', () async {
      final ok = await openExternalLink(
        privacyPolicyUrl,
        launcher: (_) async => false,
      );
      expect(ok, isFalse);
    });

    test('لو حصل خطأ في الفتح ما يقعش التطبيق ونرجع للنسخ', () async {
      final ok = await openExternalLink(
        privacyPolicyUrl,
        launcher: (_) async => throw Exception('no browser'),
      );
      expect(ok, isFalse);
    });

    test('رابط غير صالح لا يفتح شيئًا', () async {
      var called = false;
      final ok = await openExternalLink(
        'مش رابط',
        launcher: (_) async {
          called = true;
          return true;
        },
      );
      expect(ok, isFalse);
      expect(called, isFalse);
    });
  });
}
