import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swap_me/core/caching/caching_helper.dart';
import 'package:swap_me/core/localization/app_localizations.dart';
import 'package:swap_me/core/theming/theming_manager.dart';
import 'package:swap_me/features/onboarding/presentation/views/onboarding_view.dart';
import 'package:swap_me/features/onboarding/presentation/views/welcome_view.dart';

Widget _app(Locale locale, bool dark) => MaterialApp(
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
      routes: {
        OnboardingView.routeName: (_) => const OnboardingView(),
        WelcomeView.routeName: (_) =>
            const Scaffold(body: Text('welcome-stub')),
      },
      initialRoute: OnboardingView.routeName,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('هدف: بداية قوية بأسلوب نون من غير فيض', () {
    for (final width in [320.0, 360.0, 390.0, 402.0]) {
      for (final (name, locale, dark) in [
        ('عربي فاتح', const Locale('ar'), false),
        ('عربي غامق', const Locale('ar'), true),
        ('إنجليزي فاتح', const Locale('en'), false),
        ('إنجليزي غامق', const Locale('en'), true),
      ]) {
        testWidgets('عرض $width $name وخط كبير', (tester) async {
          SharedPreferences.setMockInitialValues({});
          await CachingHelper.init();
          tester.view.physicalSize = Size(width, 760);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(_app(locale, dark));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('onboarding_next')), findsOneWidget);
          expect(find.byKey(const Key('onboarding_skip')), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('التالي بيمشي ٤ خطوات وبعدين زر البدء بيودي للترحيب',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CachingHelper.init();
      await tester.pumpWidget(_app(const Locale('ar'), false));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('onboarding_next')));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('onboarding_start')), findsOneWidget);
      expect(find.byKey(const Key('onboarding_skip')), findsNothing);
      await tester.tap(find.byKey(const Key('onboarding_start')));
      await tester.pumpAndSettle();
      expect(find.text('welcome-stub'), findsOneWidget);
      expect(CachingHelper.getBool('onBoarding'), isTrue);
    });

    testWidgets('التخطي بيودي للترحيب على طول', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CachingHelper.init();
      await tester.pumpWidget(_app(const Locale('en'), true));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_skip')));
      await tester.pumpAndSettle();
      expect(find.text('welcome-stub'), findsOneWidget);
    });
  });
}
