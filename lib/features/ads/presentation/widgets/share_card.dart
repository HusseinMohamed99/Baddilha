import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:swap_me/core/deep_link/ad_link.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/widgets/images/app_network_image.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';

/// Identity share card rendered to a PNG for the system share sheet:
/// navy night, the 3D hands logo, the ad photo and name, what the
/// owner wants in exchange, and the deep link printed on the card —
/// so the share is an image + link, never plain text alone.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.ad});

  final AdsModel ad;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      width: 360,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF0E0F4F), Color(0xFF2F6BFF), Color(0xFF7B4CF0)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(AppAssets.logo, width: 48, height: 48),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.appTitle,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AppNetworkImage(
              imageUrl: ad.image,
              height: 220,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            ad.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (ad.swapProductName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${l10n.wantsToSwapWith} ${ad.swapProductName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.cairo(
                color: const Color(0xFFEEF2FF),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            AdLink.landingUrl(ad.adId),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders [ShareCard] off-screen and returns PNG bytes, or null when
/// capture fails (caller falls back to text+link sharing).
Future<Uint8List?> captureShareCardPng(
  BuildContext context,
  AdsModel ad,
) async {
  final boundaryKey = GlobalKey();
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -1000,
      top: 0,
      child: Material(
        color: Colors.transparent,
        child: RepaintBoundary(
          key: boundaryKey,
          child: ShareCard(ad: ad),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  try {
    // Let the ad photo and fonts paint before capturing.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  } finally {
    entry.remove();
  }
}
