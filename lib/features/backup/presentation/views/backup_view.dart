import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_spacing.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/buttons/app_button.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';
import 'package:swap_me/core/widgets/snackbars/app_toast.dart';
import 'package:swap_me/features/backup/data/background_backup.dart';
import 'package:swap_me/features/backup/data/backup_model.dart';
import 'package:swap_me/features/backup/data/backup_service.dart';
import 'package:swap_me/features/backup/data/drive_backup_service.dart';

/// Backup screen (noon-style rows, Baddilha identity): real file
/// export/import with preview + confirmation before any write,
/// Drive appData backup, and the background-upload switch (off by
/// default). Drive states are honest: not-configured builds say so.
class BackupView extends StatefulWidget {
  const BackupView({super.key});
  static const String routeName = 'backup';

  @override
  State<BackupView> createState() => _BackupViewState();
}

class _BackupViewState extends State<BackupView> {
  final _drive = DriveBackupService();
  bool _busy = false;
  late bool _backgroundEnabled = BackgroundBackup.isEnabled;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on DriveBackupException catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      showAppToast(
        text: switch (e.error) {
          DriveBackupError.notConfigured => l10n.backupDriveNotConfigured,
          DriveBackupError.needsSignIn => l10n.backupDriveNeedsSignIn,
          DriveBackupError.cancelled => l10n.cancel,
          _ => l10n.backupFailed,
        },
        state: AppToastState.error,
      );
    } catch (_) {
      if (mounted) {
        showAppToast(
            text: context.l10n.backupFailed, state: AppToastState.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportFile() => _run(() async {
        final backup = BackupService.collect();
        final saved = await FilePicker.saveFile(
          fileName: backup.fileName,
          bytes: Uint8List.fromList(backup.encode()),
          mimeType: 'application/json',
        );
        if (saved != null && mounted) {
          showAppToast(
              text: context.l10n.backupExported, state: AppToastState.success);
        }
      });

  Future<void> _importBytes(List<int> bytes) async {
    final BaddilhaBackup backup;
    try {
      backup = BaddilhaBackup.decode(bytes);
    } on FormatException {
      if (mounted) {
        showAppToast(
            text: context.l10n.backupInvalidFile, state: AppToastState.error);
      }
      return;
    }
    if (!mounted) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.backupImportPreviewTitle),
        content: Text(l10n.backupImportPreviewBody(
          backup.exportedAt.toLocal().toString().split('.').first,
          backup.itemCount,
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.backupConfirmImport),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await BackupService.apply(backup);
    if (mounted) {
      showAppToast(text: l10n.backupImported, state: AppToastState.success);
    }
  }

  Future<void> _importFile() => _run(() async {
        final picked = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['json'],
        );
        if (picked.isEmpty) return;
        await _importBytes(await picked.single.readAsBytes());
      });

  Future<void> _driveUpload() => _run(() async {
        await _drive.signIn();
        final backup = BackupService.collect();
        await _drive.upload(backup.fileName, backup.encode());
        if (mounted) {
          showAppToast(
              text: context.l10n.backupDriveUploaded,
              state: AppToastState.success);
        }
      });

  Future<void> _driveRestore() => _run(() async {
        await _drive.signIn();
        final files = await _drive.list();
        if (files.isEmpty) {
          if (mounted) {
            showAppToast(
                text: context.l10n.backupDriveEmpty,
                state: AppToastState.error);
          }
          return;
        }
        await _importBytes(await _drive.download(files.first.id));
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.navy,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                AppIcon(AppAssets.iconShield,
                    size: 32, color: context.colors.secondary),
                Gaps.w12,
                Expanded(
                  child: Text(
                    l10n.backupBody,
                    style: context.textStyles.body
                        .copyWith(color: context.colors.onPrimary),
                  ),
                ),
              ],
            ),
          ),
          Gaps.h20,
          AppButton.primary(
            label: l10n.backupExportFile,
            iconPath: AppAssets.iconUpload,
            isLoading: _busy,
            onPressed: _busy ? null : _exportFile,
          ),
          Gaps.h12,
          AppButton.outlined(
            label: l10n.backupImportFile,
            iconPath: AppAssets.iconBookmark,
            onPressed: _busy ? null : _importFile,
          ),
          Gaps.h24,
          Text(l10n.backupDriveTitle, style: context.textStyles.title),
          Gaps.h8,
          Text(l10n.backupDriveBody,
              style: context.textStyles.body
                  .copyWith(color: context.colors.muted)),
          if (!DriveBackupService.isConfigured) ...[
            Gaps.h8,
            Text(l10n.backupDriveNotConfigured,
                style: context.textStyles.caption
                    .copyWith(color: context.colors.warning)),
          ],
          Gaps.h12,
          AppButton.accent(
            label: l10n.backupDriveUpload,
            iconPath: AppAssets.iconUpload,
            isLoading: _busy,
            onPressed: _busy ? null : _driveUpload,
          ),
          Gaps.h12,
          AppButton.outlined(
            label: l10n.backupDriveRestore,
            iconPath: AppAssets.iconCheck,
            onPressed: _busy ? null : _driveRestore,
          ),
          Gaps.h24,
          Card(
            child: SwitchListTile(
              secondary:
                  AppIcon(AppAssets.iconClock, color: context.colors.accent),
              title: Text(l10n.backupBackgroundTitle),
              subtitle: Text(l10n.backupBackgroundBody),
              value: _backgroundEnabled,
              onChanged: (value) async {
                setState(() => _backgroundEnabled = value);
                await BackgroundBackup.setEnabled(value);
              },
            ),
          ),
        ],
      ),
    );
  }
}
