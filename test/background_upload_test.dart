import 'dart:convert';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_me/core/network/background_image_uploader.dart';
import 'package:swap_me/core/network/cloudinary_image_service.dart';

void main() {
  group('هدف: رفع صور الإعلان يكمل في الخلفية بتقدم صادق', () {
    test('المهمة بتتبني لعنوان الرفع الصحيح وبملف الصورة نفسه', () {
      final task = BackgroundImageUploader.buildTask(
        '/data/cache/photo1.jpg',
        'photo1.jpg',
      );
      expect(task.url, CloudinaryImageService.uploadUri.toString());
      expect(task.filename, 'photo1.jpg');
      expect(task.directory, 'data/cache'); // root-relative
      expect(task.fileField, 'file');
      expect(task.fields['upload_preset'], CloudinaryImageService.uploadPreset);
      expect(task.updates, Updates.statusAndProgress);
    });

    test('التقدم الكلي بيحسب الصور الخالصة وكسر الصورة الحالية الحقيقي', () {
      expect(
        overallUploadProgress(completed: 1, total: 4, currentFraction: 0.5),
        0.375,
      );
      expect(
        overallUploadProgress(completed: 0, total: 0, currentFraction: 1),
        0,
      );
      // كسر برّه المدى بيتلجم مش بيعدّي ١٠٠٪
      expect(
        overallUploadProgress(completed: 3, total: 4, currentFraction: 9),
        1,
      );
    });

    test('الرفع الناجح بيرجع رابط الصورة وبيبلّغ التقدم الحقيقي', () async {
      final fractions = <double>[];
      final uploader = BackgroundImageUploader(
        runner: (task, {onProgress, onStatus}) async {
          onProgress?.call(0.25);
          onProgress?.call(1);
          return (
            statusCode: 200,
            body: jsonEncode({'secure_url': 'https://example.com/photo1.jpg'}),
          );
        },
      );
      final url = await uploader.upload(
        '/data/cache/photo1.jpg',
        'photo1.jpg',
        onProgress: fractions.add,
      );
      expect(url, 'https://example.com/photo1.jpg');
      expect(fractions, [0.25, 1]);
    });

    test('رفض السيرفر بيظهر كخطأ صادق مش نجاح وهمي', () async {
      final uploader = BackgroundImageUploader(
        runner: (task, {onProgress, onStatus}) async => (
          statusCode: 400,
          body: jsonEncode({
            'error': {'message': 'bad preset'}
          }),
        ),
      );
      expect(
        () => uploader.upload('/data/cache/p.jpg', 'p.jpg'),
        throwsA(isA<CloudinaryUploadException>()),
      );
    });

    test('التحقق من الحجم والنوع بيحصل قبل الرفع من غير تحميل الملف', () {
      expect(
        () => CloudinaryImageService.validateMeta(0, fileName: 'p.jpg'),
        throwsA(isA<CloudinaryUploadException>()),
      );
      expect(
        () => CloudinaryImageService.validateMeta(100, fileName: 'p.gif'),
        throwsA(isA<CloudinaryUploadException>()),
      );
      CloudinaryImageService.validateMeta(100, fileName: 'p.webp');
    });
  });
}
