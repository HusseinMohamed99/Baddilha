import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swap_me/core/auth/app_session.dart';
import 'package:swap_me/core/caching/caching_helper.dart';
import 'package:swap_me/core/localization/app_localizations.dart';
import 'package:swap_me/core/preferences/app_preferences_cubit.dart';
import 'package:swap_me/core/routing/screen_args.dart';
import 'package:swap_me/core/theming/theming_manager.dart';
import 'package:swap_me/features/ads/data/discovery.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';
import 'package:swap_me/features/ads/presentation/views/ad_details_view.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_card.dart';
import 'package:swap_me/features/auth/data/model/user_model.dart';
import 'package:swap_me/features/catalog/data/model/category_model.dart';
import 'package:swap_me/features/catalog/data/model/product_model.dart';
import 'package:swap_me/features/catalog/presentation/views/home_view.dart';
import 'package:swap_me/features/profile/presentation/views/profile_view.dart';
import 'package:swap_me/features/ratings/data/model/rating_models.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';
import 'package:swap_me/features/shell/presentation/views/layout_view.dart';
import 'package:swap_me/features/swap_requests/data/model/swap_request_model.dart';

AdsModel _ad({
  String id = 'a1',
  String owner = 'owner1',
  String name = 'آيفون ١٣ — ١٢٨ جيجا، بطارية ٩١٪، مع العلبة والشاحن الأصلي',
  String swap = 'لابتوب',
}) {
  return AdsModel(
    adId: id,
    iD: owner,
    name: name,
    image: '',
    images: const ['https://example.com/1.jpg', 'https://example.com/2.jpg'],
    desc: 'وصف الإعلان بالتفصيل عشان اللي هيقايض يعرف الحالة.',
    categoryName: 'إلكترونيات',
    productName: 'موبايلات',
    swapCategoryName: 'إلكترونيات',
    swapProductName: swap,
    dateTime: DateTime.now().toIso8601String(),
    cityId: 'cairo',
    area: 'مدينة نصر',
    condition: 'used_excellent',
    cashDifferenceMode: 'pure_swap',
    viewsCount: 412,
    favoritesCount: 18,
    expiresAt: DateTime.now().add(const Duration(days: 20)).toIso8601String(),
  );
}

SwapCubit _seededCubit() {
  final cubit = SwapCubit();
  cubit.category = [
    CategoryMainModel(cId: 'c1', name: 'إلكترونيات', image: ''),
    CategoryMainModel(cId: 'c2', name: 'أثاث', image: ''),
    CategoryMainModel(cId: 'c3', name: 'موضة', image: ''),
  ];
  cubit.ads = [
    _ad(),
    _ad(
        id: 'a2',
        owner: 'owner2',
        name: 'كنبة ثلاثية قماش رمادي',
        swap: 'مكتب'),
    _ad(
        id: 'a3',
        owner: 'owner3',
        name: 'سماعات لاسلكية بعزل ضوضاء',
        swap: 'ساعة ذكية'),
    _ad(
        id: 'a4',
        owner: 'owner4',
        name: 'عجلة جبلية ٢٩ بوصة',
        swap: 'كونسول ألعاب'),
  ];
  cubit.userAds = [
    _ad(id: 'mine1', owner: 'me', name: 'مكتب خشب زان، ١٢٠ سم', swap: 'كنبة'),
  ];
  cubit.userModel = UserModel(
    uId: 'me',
    firstName: 'حسين',
    lastName: 'محمد',
    email: 'hussein@example.com',
    image: '',
    phone: '01000000000',
    isEmailVerified: true,
  );
  cubit.userStatsById['owner1'] = const UserRatingStats(
    uid: 'owner1',
    averageStars: 4.8,
    ratingsCount: 23,
    completedSwapsCount: 23,
  );
  cubit.userStatsById['me'] = const UserRatingStats(
    uid: 'me',
    averageStars: 4.9,
    ratingsCount: 31,
    completedSwapsCount: 31,
  );
  cubit.favorites = [cubit.ads[1]];
  cubit.favoriteIds = {'a2'};
  cubit.recordRecentlyViewed(cubit.ads[2]);
  cubit.incomingSwapRequests = [
    const SwapRequestModel(
      id: 'r1',
      senderId: 'owner1',
      receiverId: 'me',
      senderAdId: 'a1',
      receiverAdId: 'mine1',
      senderAdName: 'آيفون ١٣',
      receiverAdName: 'مكتب خشب زان',
    ),
    const SwapRequestModel(
      id: 'r2',
      senderId: 'owner2',
      receiverId: 'me',
      senderAdId: 'a2',
      receiverAdId: 'mine1',
      senderAdName: 'كنبة ثلاثية',
      receiverAdName: 'مكتب خشب زان',
    ),
  ];
  return cubit;
}

Widget _app(
  SwapCubit cubit,
  Widget home, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.3,
  Map<String, WidgetBuilder> routes = const {},
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => AppPreferencesCubit()),
      BlocProvider.value(value: cubit),
    ],
    child: MaterialApp(
      theme: ThemingManager.light,
      darkTheme: ThemingManager.dark,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      routes: routes,
      home: home,
    ),
  );
}

void _setSize(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await CachingHelper.init();
  });

  setUp(() => AppSession.userId = null);
  tearDown(() => AppSession.userId = null);

  for (final width in [320.0, 360.0, 390.0, 402.0]) {
    testWidgets('الرئيسية بأسلوب نون ما بتفيضش على عرض $width وخط كبير',
        (tester) async {
      _setSize(tester, width);
      final cubit = _seededCubit();
      await tester.pumpWidget(_app(cubit, const Scaffold(body: HomeView())));
      await tester.pump();
      expect(find.text('المنزل'), findsOneWidget);
      expect(find.text('بحث عن الساعات الذكية'), findsOneWidget);
      expect(find.textContaining('مقايضات قريبة منك'), findsOneWidget);
      expect(find.textContaining('١٠٠٪ مقايضة من غير كاش'), findsOneWidget);
      expect(find.text('قايض أثاثك'), findsOneWidget);
      expect(find.text('Ad'), findsWidgets);
      expect(find.text('قايض حسب الفئة'), findsOneWidget);
      expect(find.text('مقترحة لك'), findsOneWidget);
      expect(find.text('الأكثر مقايضة'), findsWidgets);
      expect(find.text('مقايضة سريعة'), findsWidgets);
      expect(find.byType(NoonRailAdCard), findsWidgets);
      expect(find.text('عرض الكل'), findsWidgets);
      expect(tester.takeException(), isNull);
      for (var i = 0;
          i < 12 && find.byType(NoonAdCard).evaluate().isEmpty;
          i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump();
      }
      expect(find.byType(NoonAdCard), findsWidgets);
      expect(find.textContaining('عاوز يقايضه بـ'), findsWidgets);
      expect(find.text('4.8'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('أقسام تحديث نون كلها موجودة بالتمرير', (tester) async {
    _setSize(tester, 390);
    final cubit = _seededCubit();
    await tester.pumpWidget(_app(cubit, const Scaffold(body: HomeView())));
    await tester.pump();
    final seen = <String>{};
    for (var i = 0; i < 14; i++) {
      for (final label in [
        'قايض حسب الفئة',
        'مقترحة لك',
        'مطابقات ميجا',
        'إعلان',
        'إعلانات شيكت عليها',
        'الأكثر مقايضة',
        'وصل جديد',
        'قايض دلوقتي',
        'أصحاب موثوقون',
        'إعلانات عجبتك قبل كده',
        'مطابقات عشانك',
        'أحدث الإعلانات',
      ]) {
        if (find.text(label).evaluate().isNotEmpty) seen.add(label);
      }
      await tester.drag(find.byType(ListView).first, const Offset(0, -650));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
    expect(
        seen,
        containsAll(<String>[
          'قايض حسب الفئة',
          'مقترحة لك',
          'إعلان',
          'إعلانات شيكت عليها',
          'وصل جديد',
          'قايض دلوقتي',
          'أصحاب موثوقون',
          'إعلانات عجبتك قبل كده',
          'أحدث الإعلانات',
        ]));
  });

  testWidgets('الرئيسية إنجليزي وغامق من غير فيض', (tester) async {
    _setSize(tester, 360);
    final cubit = _seededCubit();
    await tester.pumpWidget(
      _app(
        cubit,
        const Scaffold(body: HomeView()),
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search for smart watches'), findsOneWidget);
    expect(find.text('Suggested for you'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('زر اطلب مقايضة في البطاقة بيفتح اختيار إعلانك', (tester) async {
    _setSize(tester, 390);
    final cubit = _seededCubit();
    await tester.pumpWidget(_app(cubit, const Scaffold(body: HomeView())));
    await tester.pump();
    for (var i = 0;
        i < 12 && find.text('اطلب مقايضة').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -700));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.text('اطلب مقايضة').first);
    await tester.pump();
    await tester.tap(find.text('اطلب مقايضة').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('اختر إعلانك اللي هتعرضه'), findsOneWidget);
    expect(find.text('مكتب خشب زان، ١٢٠ سم'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('التنقل السفلي خمسة وبشارة طلباتي حقيقية', (tester) async {
    _setSize(tester, 390);
    final cubit = _seededCubit();
    await tester.pumpWidget(_app(cubit, const LayoutView()));
    await tester.pump();
    for (final label in ['الرئيسية', 'الفئات', 'مقايضات', 'حسابي', 'طلباتي']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Two seeded pending incoming requests.
    expect(find.text('2'), findsWidgets);
    await tester.tap(find.text('الفئات').last);
    await tester.pump();
    expect(cubit.currentIndex, 1);
    expect(find.text('إلكترونيات'), findsWidgets);
    await tester.tap(find.text('طلباتي').last);
    await tester.pump();
    expect(cubit.currentIndex, 4);
    expect(find.text('طلبات المقايضة والمحادثات'), findsOneWidget);
    expect(find.text('واردة'), findsWidgets);
    expect(find.text('صادرة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تفاصيل الإعلان بأسلوب صفحة منتج نون وزر لاصق', (tester) async {
    _setSize(tester, 360);
    final cubit = _seededCubit();
    final ad = cubit.ads.first;
    await tester.pumpWidget(
      _app(
        cubit,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AdDetailsView.routeName,
                  arguments: ScreenArgs(
                    adsModel: ad,
                    categoryMainModel: CategoryMainModel(
                      cId: 'c1',
                      name: 'إلكترونيات',
                      image: '',
                    ),
                    productModel: ProductModel(
                      pId: 'p1',
                      name: 'موبايلات',
                      image: '',
                    ),
                  ),
                ),
                child: const Text('افتح'),
              ),
            ),
          ),
        ),
        routes: {AdDetailsView.routeName: (_) => const AdDetailsView()},
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('تفاصيل الإعلان'), findsOneWidget);
    expect(find.text('عاوز يقايضه بـ'), findsOneWidget);
    expect(find.text('لابتوب'), findsWidgets);
    expect(find.text('مش للبيع'), findsOneWidget);
    expect(find.textContaining('مكان عام وآمن'), findsOneWidget);
    expect(find.text('صاحب الإعلان'), findsOneWidget);
    expect(find.text('اطلب مقايضة بإعلانك'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
    await tester.pump();
    expect(find.text('إعلانات مشابهة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('حسابي: ترحيب وبلاطات وإعلانات نشطة وصفوف', (tester) async {
    _setSize(tester, 390);
    final cubit = _seededCubit();
    await tester.pumpWidget(
      _app(cubit, const Scaffold(body: ProfileView())),
    );
    await tester.pump();
    // Session was empty during init (no Firebase in tests), which
    // clears my ads; re-seed and rebuild like a real load would.
    AppSession.userId = 'me';
    cubit.userAds = [
      _ad(id: 'mine1', owner: 'me', name: 'مكتب خشب زان، ١٢٠ سم', swap: 'كنبة'),
    ];
    cubit.setAdsSort(AdsSort.oldest);
    await tester.pump();
    expect(find.text('أهلًا، حسين'), findsOneWidget);
    expect(find.text('إعلاناتي'), findsWidgets);
    expect(find.text('مقايضاتي'), findsOneWidget);
    expect(find.text('المفضلة'), findsWidgets);
    expect(find.text('تقييماتي'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.pump();
    expect(find.text('إعلاناتي النشطة'), findsOneWidget);
    expect(find.text('مكتب خشب زان، ١٢٠ سم'), findsOneWidget);
    expect(find.text('تعديل الإعلان'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -2500));
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, -2500));
    await tester.pump();
    expect(find.text('تسجيل الخروج'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
