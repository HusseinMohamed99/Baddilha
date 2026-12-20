import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('أيقونات الهوية المترجمة وقت البناء', () {
    test('كل أيقونة بتتوصل مترجمة مش نص SVG خام', () async {
      for (final asset in AppAssets.allIcons) {
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List();
        expect(bytes, isNotEmpty, reason: asset);
        final first = bytes.firstWhere(
          (b) => b != 0x20 && b != 0x0A && b != 0x0D && b != 0x09,
          orElse: () => 0,
        );
        // Raw SVG text starts with '<'; the compiled vector format
        // produced by vector_graphics_compiler does not.
        expect(first, isNot(0x3C), reason: '$asset لسه SVG خام');
      }
    });

    for (final (name, brightness, direction) in [
      ('عربي فاتح', Brightness.light, TextDirection.rtl),
      ('عربي غامق', Brightness.dark, TextDirection.rtl),
      ('إنجليزي فاتح', Brightness.light, TextDirection.ltr),
      ('إنجليزي غامق', Brightness.dark, TextDirection.ltr),
    ]) {
      testWidgets('كل الأيقونات بتظهر من غير أخطاء ($name)', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Wrap(
                    children: [
                      for (final asset in AppAssets.allIcons)
                        AppIcon(asset, size: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
            find.byType(SvgPicture), findsNWidgets(AppAssets.allIcons.length));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
