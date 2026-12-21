import 'package:flutter/material.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';

/// Shared pieces of the approved noon-style layout (phase 1), in
/// Baddilha's navy/blue/violet identity. Screens compose these so
/// the header band, section rows and chevrons look identical
/// everywhere, light and dark, Arabic and English.

/// Forward chevron that follows reading direction: pointing to the
/// inline-end side (left in Arabic, right in English). [AppIcon]
/// mirrors the back chevron in RTL, so flipping once more turns it
/// into the forward chevron in both directions.
class ForwardChevron extends StatelessWidget {
  const ForwardChevron({super.key, this.size = 20, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Transform.flip(
      flipX: true,
      child: AppIcon(
        AppAssets.iconBack,
        size: size,
        color: color ?? context.colors.muted,
      ),
    );
  }
}

/// Section title row with an optional «عرض الكل» action at the
/// inline end, like the noon home sections.
class NoonSectionHeader extends StatelessWidget {
  const NoonSectionHeader({
    super.key,
    required this.title,
    this.onViewAll,
  });

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.title.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (onViewAll != null)
            InkWell(
              onTap: onViewAll,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.viewAll,
                      style: context.textStyles.caption.copyWith(
                        color: context.colors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    ForwardChevron(size: 16, color: context.colors.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Navy header band used by the shell tabs that are not the home
/// (matches, requests, categories): title, optional subtitle and
/// trailing actions, plus a back button when the screen was pushed
/// as a route instead of shown as a tab.
class NoonHeaderBand extends StatelessWidget {
  const NoonHeaderBand({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      color: colors.navy,
      padding: EdgeInsets.fromLTRB(
        14,
        MediaQuery.paddingOf(context).top + 10,
        14,
        16,
      ),
      child: Row(
        children: [
          if (showBack) ...[
            IconButton(
              tooltip: context.l10n.back,
              onPressed: () => Navigator.maybePop(context),
              icon: AppIcon(AppAssets.iconBack, color: colors.onPrimary),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.headline.copyWith(
                    color: colors.onPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.caption.copyWith(
                      color: colors.secondary,
                      fontSize: 12.5,
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Green rating badge (`٤٫٨ ★`) from the noon card. The star is the
/// identity star icon; the number is the owner's real average.
class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.success,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: context.textStyles.caption.copyWith(
              color: dark ? colors.navy : colors.onPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 2),
          AppIcon(
            AppAssets.iconStarFilled,
            size: 11,
            color: dark ? colors.navy : colors.onPrimary,
          ),
        ],
      ),
    );
  }
}

/// Dark-green badge flush with the card photo's top-start corner,
/// rounded only at its bottom-end corner — noon's «الأكثر مقايضة»
/// ribbon, in Baddilha green.
class GreenTopBadge extends StatelessWidget {
  const GreenTopBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.success,
        borderRadius: const BorderRadiusDirectional.only(
          bottomEnd: Radius.circular(10),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textStyles.caption.copyWith(
          color: dark ? colors.navy : colors.onPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

/// Slanted yellow «مقايضة سريعة» ribbon from noon's express badge,
/// shown only for pure-swap ads (no cash difference).
class QuickSwapBadge extends StatelessWidget {
  const QuickSwapBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Transform.rotate(
      angle: -0.035,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 3, 14, 3),
        decoration: BoxDecoration(
          color: colors.warning,
          borderRadius: const BorderRadiusDirectional.only(
            topEnd: Radius.circular(999),
            bottomEnd: Radius.circular(999),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.caption.copyWith(
            color: colors.navy,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
