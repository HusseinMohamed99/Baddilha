import 'package:swap_me/core/caching/caching_helper.dart';
import 'package:swap_me/core/helpers/constants/app_constants.dart';
import 'package:swap_me/features/backup/data/backup_model.dart';

/// Collects/applies the local backup. [apply] is only ever called
/// after the user saw the preview and confirmed — importing never
/// writes silently.
abstract final class BackupService {
  static BaddilhaBackup collect({DateTime? now}) => BaddilhaBackup(
        exportedAt: now ?? DateTime.now(),
        appVersion: AppConstants.appVersion,
        languageCode: CachingHelper.getString(AppConstants.languageCacheKey),
        themeMode: CachingHelper.getString(AppConstants.themeCacheKey),
        searchHistory:
            CachingHelper.getStringList(AppConstants.searchHistoryCacheKey),
        recentlyViewed:
            CachingHelper.getStringList(AppConstants.recentlyViewedCacheKey),
        adDraft: CachingHelper.getString(AppConstants.adDraftCacheKey),
        onboardingDone: CachingHelper.getBool('onBoarding') ?? false,
      );

  static Future<void> apply(BaddilhaBackup backup) async {
    if (backup.languageCode != null) {
      await CachingHelper.saveString(
          AppConstants.languageCacheKey, backup.languageCode!);
    }
    if (backup.themeMode != null) {
      await CachingHelper.saveString(
          AppConstants.themeCacheKey, backup.themeMode!);
    }
    await CachingHelper.saveStringList(
        AppConstants.searchHistoryCacheKey, backup.searchHistory);
    await CachingHelper.saveStringList(
        AppConstants.recentlyViewedCacheKey, backup.recentlyViewed);
    if (backup.adDraft != null) {
      await CachingHelper.saveString(
          AppConstants.adDraftCacheKey, backup.adDraft!);
    }
    if (backup.onboardingDone) {
      await CachingHelper.saveBool('onBoarding', true);
    }
  }
}
