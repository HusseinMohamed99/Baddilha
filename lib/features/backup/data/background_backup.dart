import 'package:flutter/widgets.dart';
import 'package:swap_me/core/caching/caching_helper.dart';
import 'package:swap_me/features/backup/data/backup_service.dart';
import 'package:swap_me/features/backup/data/drive_backup_service.dart';
import 'package:workmanager/workmanager.dart';

/// Background Drive backup: OFF by default. Nothing is scheduled
/// until the user turns the switch on in the backup screen, and
/// turning it off cancels the task. The background run never
/// prompts: it uploads only when a Google account is already signed
/// in with the appData scope authorized; otherwise it fails
/// honestly (returns false) and the next foreground visit can fix it.
abstract final class BackgroundBackup {
  static const String uniqueName = 'baddilha-drive-backup';
  static const String taskName = 'baddilhaDriveBackup';
  static const String enabledCacheKey = 'drive_backup_background_enabled';

  static bool get isEnabled => CachingHelper.getBool(enabledCacheKey) ?? false;

  static Future<void> setEnabled(bool enabled) async {
    await CachingHelper.saveBool(enabledCacheKey, enabled);
    if (enabled) {
      await Workmanager().initialize(backgroundBackupDispatcher);
      await Workmanager().registerPeriodicTask(
        uniqueName,
        taskName,
        frequency: const Duration(hours: 24),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
      );
    } else {
      await Workmanager().cancelByUniqueName(uniqueName);
    }
  }
}

@pragma('vm:entry-point')
void backgroundBackupDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await CachingHelper.init();
      if (!BackgroundBackup.isEnabled) return true;
      final backup = BackupService.collect();
      await DriveBackupService().upload(
        backup.fileName,
        backup.encode(),
        interactive: false,
      );
      return true;
    } catch (_) {
      // Not signed in / not configured / offline: report failure to
      // the OS scheduler instead of pretending the backup happened.
      return false;
    }
  });
}
