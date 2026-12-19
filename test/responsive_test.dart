import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_me/core/localization/app_localizations.dart';
import 'package:swap_me/core/theming/theming_manager.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_card.dart';
import 'package:swap_me/features/onboarding/presentation/views/welcome_view.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';

Widget _app(Widget child, double width, {double textScale = 1.3}) {
  return MaterialApp(
    theme: ThemingManager.light,
    locale: const Locale('ar'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: Size(width, 800),
        textScaler: TextScaler.linear(textScale),
      ),
      child: c!,
    ),
    home: BlocProvider(
      create: (_) => SwapCubit(),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  final ad = AdsModel(
    adId: 'a1',
    iD: 'u2',
    name: 'آيفون ١٥ برو ماكس بحالة ممتازة جدًا ومعاه كل مشتملاته الأصلية',
    image: '',
    desc: 'وصف طويل للإعلان عشان نختبر المقاسات',
    categoryName: 'إلكترونيات',
    productName: 'موبايلات',
    swapProductName: 'لابتوب خفيف للشغل والدراسة',
    dateTime: DateTime.now().toIso8601String(),
    cityId: 'cairo',
    area: 'مدينة نصر',
  );

  for (final width in [320.0, 360.0, 390.0, 402.0]) {
    testWidgets('كارت الإعلان ما بيفيضش على عرض $width وخط كبير',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(AdCard(ad: ad), width));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('شاشة الترحيب ما بتفيضش على عرض $width وخط كبير',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const WelcomeView(), width));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('سهم الرجوع بيتبع اتجاه القراءة العربي', (tester) async {
    await tester.pumpWidget(_app(const WelcomeView(), 360));
    await tester.pump();
    expect(Directionality.of(tester.element(find.byType(WelcomeView))),
        TextDirection.rtl);
  });
}
