import 'package:background_downloader/background_downloader.dart';
import 'package:swap_me/core/network/cloudinary_image_service.dart';

/// One background upload run, abstracted so tests never touch the
/// platform channel. Returns the response body on completion.
typedef BackgroundUploadRunner = Future<({int statusCode, String body})>
    Function(
  UploadTask task, {
  void Function(double progress)? onProgress,
  void Function(TaskStatus status)? onStatus,
});

/// Uploads one ad photo to Cloudinary through the OS background
/// transfer service (background_downloader), so leaving the app or
/// locking the phone does not kill the upload. Progress is the real
/// fraction reported by the OS — never a simulated timer.
///
/// Honest limits: the picked file lives in the image-picker cache;
/// if the OS purges that cache before the transfer runs, the task
/// fails and the caller surfaces the error (the ad is not created
/// with missing photos). Verified on VM/CI only until a real-device
/// trial.
class BackgroundImageUploader {
  BackgroundImageUploader({BackgroundUploadRunner? runner})
      : _runner = runner ?? _platformRunner;

  final BackgroundUploadRunner _runner;

  static Future<({int statusCode, String body})> _platformRunner(
    UploadTask task, {
    void Function(double progress)? onProgress,
    void Function(TaskStatus status)? onStatus,
  }) async {
    final update = await FileDownloader().upload(
      task,
      onProgress: onProgress,
      onStatus: onStatus,
    );
    if (update.status != TaskStatus.complete) {
      throw CloudinaryUploadException(
        'Background upload ended as ${update.status.name}',
        retryable: update.status == TaskStatus.failed,
      );
    }
    return (
      statusCode: update.responseStatusCode ?? 200,
      body: update.responseBody ?? '',
    );
  }

  /// Builds the Cloudinary multipart upload task for [filePath].
  static UploadTask buildTask(String filePath, String fileName) {
    final slash = filePath.lastIndexOf('/');
    final directory = slash > 0 ? filePath.substring(0, slash) : '';
    return UploadTask(
      url: CloudinaryImageService.uploadUri.toString(),
      filename: fileName,
      directory: directory,
      baseDirectory: BaseDirectory.root,
      fileField: 'file',
      mimeType: CloudinaryImageService.contentTypeFor(fileName),
      fields: const {'upload_preset': CloudinaryImageService.uploadPreset},
      updates: Updates.statusAndProgress,
      retries: 2,
      group: 'baddilha-ad-images',
      displayName: fileName,
    );
  }

  /// Uploads and returns the Cloudinary secure URL.
  /// [onProgress] receives the real 0..1 fraction for this file.
  Future<String> upload(
    String filePath,
    String fileName, {
    void Function(double progress)? onProgress,
    void Function(TaskStatus status)? onStatus,
  }) async {
    final result = await _runner(
      buildTask(filePath, fileName),
      onProgress: onProgress,
      onStatus: onStatus,
    );
    return CloudinaryImageService.parseUploadResponse(
      result.statusCode,
      result.body,
    );
  }
}

/// Overall honest progress across [total] photos: completed photos
/// plus the real fraction of the one currently uploading.
double overallUploadProgress({
  required int completed,
  required int total,
  required double currentFraction,
}) {
  if (total <= 0) return 0;
  final clamped = currentFraction.clamp(0.0, 1.0);
  return ((completed + clamped) / total).clamp(0.0, 1.0);
}
