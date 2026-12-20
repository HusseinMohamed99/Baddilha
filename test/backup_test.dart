import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swap_me/core/caching/caching_helper.dart';
import 'package:swap_me/core/helpers/constants/app_constants.dart';
import 'package:swap_me/core/localization/app_localizations.dart';
import 'package:swap_me/core/theming/theming_manager.dart';
import 'package:swap_me/features/backup/data/background_backup.dart';
import 'package:swap_me/features/backup/data/backup_model.dart';
import 'package:swap_me/features/backup/data/backup_service.dart';
import 'package:swap_me/features/backup/data/drive_backup_service.dart';
import 'package:swap_me/features/backup/presentation/views/backup_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('هدف: النسخة الاحتياطية ملف حقيقي آمن', () {
    test('التصدير والاستيراد بيرجعوا نفس البيانات من غير حساب أو توكن', () {
      final backup = BaddilhaBackup(
        exportedAt: DateTime.utc(2026, 12, 20, 10),
        appVersion: '2.2.0',
        languageCode: 'ar',
        themeMode: 'dark',
        searchHistory: const ['عجلة', 'موبايل'],
        recentlyViewed: const ['ad1'],
        adDraft: '{"title":"كرسي"}',
        onboardingDone: true,
      );
      final text = utf8.decode(backup.encode());
      expect(text, isNot(contains('uId')));
      expect(text, isNot(contains('token')));
      final restored = BaddilhaBackup.decode(backup.encode());
      expect(restored.searchHistory, ['عجلة', 'موبايل']);
      expect(restored.themeMode, 'dark');
      expect(restored.itemCount, 4);
      expect(restored.fileName, startsWith('baddilha-backup-'));
    });

    test('ملف غريب أو نسخة أحدث من التطبيق بتترفض قبل أي كتابة', () {
      expect(() => BaddilhaBackup.decode(utf8.encode('{"x":1}')),
          throwsFormatException);
      expect(() => BaddilhaBackup.decode(utf8.encode('مش json')),
          throwsFormatException);
      final future = jsonEncode({
        'format': 'baddilha-backup',
        'version': 99,
      });
      expect(() => BaddilhaBackup.decode(utf8.encode(future)),
          throwsFormatException);
    });

    test('القيم الغريبة في الملف بتتنضف مش بتتكتب زي ما هي', () {
      final restored = BaddilhaBackup.decode(utf8.encode(jsonEncode({
        'format': 'baddilha-backup',
        'version': 1,
        'languageCode': 'xx',
        'themeMode': 'neon',
        'searchHistory': List.filled(50, 'بحث'),
      })));
      expect(restored.languageCode, isNull);
      expect(restored.themeMode, isNull);
      expect(restored.searchHistory.length, 10);
    });

    test('الجمع والتطبيق على الجهاز بيحفظوا التفضيلات والتاريخ', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.languageCacheKey: 'en',
        AppConstants.searchHistoryCacheKey: ['bike'],
      });
      await CachingHelper.init();
      final collected = BackupService.collect(now: DateTime.utc(2026));
      expect(collected.languageCode, 'en');
      await BackupService.apply(BaddilhaBackup(
        exportedAt: DateTime.utc(2026),
        appVersion: '2.2.0',
        languageCode: 'ar',
        themeMode: 'dark',
        searchHistory: const ['عجلة'],
      ));
      expect(CachingHelper.getString(AppConstants.languageCacheKey), 'ar');
      expect(CachingHelper.getStringList(AppConstants.searchHistoryCacheKey),
          ['عجلة']);
    });

    test('درايف: صلاحية مجلد التطبيق بس، وغير المفعّل بيقول بصراحة', () {
      expect(
          driveAppDataScope, 'https://www.googleapis.com/auth/drive.appdata');
      // من غير --dart-define لمعرّف العميل، درايف مش مفعّل ومش بيدّعي العكس.
      expect(DriveBackupService.isConfigured, isFalse);
      expect(
        mapGoogleSignInError(Exception('DEVELOPER_ERROR')),
        DriveBackupError.notConfigured,
      );
    });

    test('الرفع في الخلفية مقفل افتراضيًا', () async {
      SharedPreferences.setMockInitialValues({});
      await CachingHelper.init();
      expect(BackgroundBackup.isEnabled, isFalse);
    });
  });

  group('هدف: شاشة النسخ الاحتياطي من غير فيض', () {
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
          tester.view.physicalSize = Size(width, 800);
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
            home: const BackupView(),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
