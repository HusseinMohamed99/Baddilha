import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_me/core/localization/app_localizations.dart';
import 'package:swap_me/core/theming/theming_manager.dart';
import 'package:swap_me/features/auth/data/social_sign_in_service.dart';
import 'package:swap_me/features/auth/presentation/widgets/social_sign_in_buttons.dart';

void main() {
  group('هدف: دخول اجتماعي صادق من غير حسابات مكررة', () {
    test('نفس الإيميل بطريقة تانية بيتصنف تعارض مش فشل عام', () {
      expect(
        mapSocialAuthErrorCode('account-exists-with-different-credential'),
        SocialSignInError.accountConflict,
      );
      expect(
        mapSocialAuthErrorCode('credential-already-in-use'),
        SocialSignInError.alreadyLinkedElsewhere,
      );
      expect(mapSocialAuthErrorCode('network-request-failed'),
          SocialSignInError.failed);
    });

    test('اسم البروفايل بيتقسم صح لأول مرة', () {
      expect(splitDisplayName('حسين محمد علي'),
          (firstName: 'حسين', lastName: 'محمد علي'));
      expect(splitDisplayName('حسين'), (firstName: 'حسين', lastName: ''));
      expect(splitDisplayName(null), (firstName: '', lastName: ''));
      expect(splitDisplayName('  '), (firstName: '', lastName: ''));
    });

    test('Apple مخفي ومقفل لحد حساب مطور، وجوجل من غير إعداد بيقول بصراحة', () {
      expect(appleSignInEnabled, isFalse);
      // من غير --dart-define لمعرّف العميل في الاختبارات.
      expect(SocialSignInService.googleConfigured, isFalse);
    });
  });

  group('هدف: أزرار الدخول الاجتماعي من غير فيض', () {
    for (final width in [320.0, 360.0, 390.0, 402.0]) {
      for (final (name, locale, dark) in [
        ('عربي فاتح', const Locale('ar'), false),
        ('عربي غامق', const Locale('ar'), true),
        ('إنجليزي فاتح', const Locale('en'), false),
        ('إنجليزي غامق', const Locale('en'), true),
      ]) {
        testWidgets('عرض $width $name وخط كبير', (tester) async {
          tester.view.physicalSize = Size(width, 700);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(MaterialApp(
            theme: dark ? ThemingManager.dark : ThemingManager.light,
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SocialSignInButtons(
                  onGoogle: () {},
                  onApple: () {},
                ),
              ),
            ),
          ));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('google_sign_in')), findsOneWidget);
          // Apple مخفي لحد حساب المطور.
          expect(find.byKey(const Key('apple_sign_in')), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
