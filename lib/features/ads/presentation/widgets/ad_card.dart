import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:swap_me/core/auth/app_session.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/helpers/formatters/app_date_formatter.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/routing/screen_args.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_spacing.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/buttons/app_button.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';
import 'package:swap_me/core/widgets/images/app_network_image.dart';
import 'package:swap_me/core/widgets/inputs/app_text_field.dart';
import 'package:swap_me/core/widgets/noon_widgets.dart';
import 'package:swap_me/core/widgets/snackbars/app_toast.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';
import 'package:swap_me/features/ads/presentation/views/ad_details_view.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_meta_widgets.dart';
import 'package:swap_me/features/catalog/data/model/category_model.dart';
import 'package:swap_me/features/catalog/data/model/product_model.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_state.dart';

/// Heart toggle bound to the cubit's favorites. Filled accent heart
/// when the ad is a favorite, muted outline otherwise.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.ad, this.circular = false});

  final AdsModel ad;

  /// Noon-style white circle over the card photo.
  final bool circular;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SwapCubit, SwapStates>(
      builder: (context, state) {
        final cubit = SwapCubit.get(context);
        final favorite = cubit.isFavorite(ad);
        final button = Semantics(
          button: true,
          label: favorite
              ? context.l10n.removeFromFavorites
              : context.l10n.addToFavorites,
          child: IconButton(
            tooltip: favorite
                ? context.l10n.removeFromFavorites
                : context.l10n.addToFavorites,
            onPressed: () => cubit.toggleFavorite(ad),
            icon: AppIcon(
              AppAssets.iconHeart,
              size: circular ? 18 : 24,
              color: favorite ? context.colors.error : context.colors.muted,
            ),
          ),
        );
        if (!circular) return button;
        return Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: context.colors.surface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: context.colors.navy.withValues(alpha: 0.18),
                  blurRadius: 5,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: button,
          ),
        );
      },
    );
  }
}

/// Availability chip shown on ad cards and details: violet "swapped"
/// once a swap request was accepted, soft blue "available" otherwise.
class AdStatusChip extends StatelessWidget {
  const AdStatusChip({super.key, required this.ad});

  final AdsModel ad;

  @override
  Widget build(BuildContext context) {
    final swapped = ad.isSwapped;
    final hidden = ad.isHidden;
    final color = hidden
        ? context.colors.error
        : swapped
            ? context.colors.accent
            : context.colors.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            hidden ? AppAssets.iconEyeOff : AppAssets.iconSwap,
            size: 14,
            color: color,
          ),
          Gaps.w4,
          Flexible(
            child: Text(
              hidden
                  ? context.l10n.adHiddenByAdmin
                  : swapped
                      ? context.l10n.adSwapped
                      : context.l10n.adAvailable,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.caption.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One ad row used by search results and favorites, in the Baddilha
/// identity. Tapping opens the ad details (category/product args are
/// rebuilt from the ad's own names when the caller has none).
class AdCard extends StatelessWidget {
  const AdCard({super.key, required this.ad, this.onTap});

  final AdsModel ad;

  /// Optional hook run when the card is tapped, before navigation
  /// (search uses it to record the chosen result in history).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: [
        ad.name,
        if (ad.categoryName.isNotEmpty) ad.categoryName,
        if (ad.productName.isNotEmpty) ad.productName,
        ad.isSwapped
            ? l10n.adSwapped
            : ad.isHidden
                ? l10n.adHiddenByAdmin
                : l10n.adAvailable,
      ].join(', '),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            onTap?.call();
            Navigator.pushNamed(
              context,
              AdDetailsView.routeName,
              arguments: ScreenArgs(
                adsModel: ad,
                categoryMainModel: CategoryMainModel(
                  cId: '',
                  name: ad.categoryName,
                  image: '',
                ),
                productModel: ProductModel(
                  pId: '',
                  name: ad.productName,
                  image: '',
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AppNetworkImage(
                    imageUrl: ad.image,
                    width: 84,
                    height: 84,
                    fit: BoxFit.cover,
                  ),
                ),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ad.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.title,
                      ),
                      Gaps.h4,
                      AdStatusChip(ad: ad),
                      Gaps.h4,
                      AdLocationLine(ad: ad),
                      Gaps.h4,
                      AdMetaChips(ad: ad),
                      Gaps.h4,
                      if (ad.categoryName.isNotEmpty ||
                          ad.productName.isNotEmpty)
                        Row(
                          children: [
                            AppIcon(
                              AppAssets.iconTag,
                              size: 18,
                              color: context.colors.secondary,
                            ),
                            Gaps.w4,
                            Expanded(
                              child: Text(
                                [
                                  ad.categoryName,
                                  ad.productName,
                                ].where((s) => s.isNotEmpty).join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textStyles.caption.copyWith(
                                  color: context.colors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      Gaps.h4,
                      Row(
                        children: [
                          AppIcon(
                            AppAssets.iconClock,
                            size: 18,
                            color: context.colors.secondary,
                          ),
                          Gaps.w4,
                          Expanded(
                            child: Text(
                              '${l10n.since} ${AppDateFormatter.daysBetween(DateTime.tryParse(ad.dateTime) ?? DateTime.now(), languageCode: Localizations.localeOf(context).languageCode)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.caption.copyWith(
                                color: context.colors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (ad.swapProductName.isNotEmpty) ...[
                        Gaps.h4,
                        Row(
                          children: [
                            AppIcon(
                              AppAssets.iconSwap,
                              size: 18,
                              color: context.colors.accent,
                            ),
                            Gaps.w4,
                            Expanded(
                              child: Text(
                                '${l10n.wantsToSwapWith} ${ad.swapProductName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textStyles.caption.copyWith(
                                  color: context.colors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                FavoriteButton(ad: ad),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens an ad's details with category/product args rebuilt from
/// the ad's own stored names (shared by every card style).
void openAdDetails(BuildContext context, AdsModel ad) {
  Navigator.pushNamed(
    context,
    AdDetailsView.routeName,
    arguments: ScreenArgs(
      adsModel: ad,
      categoryMainModel: CategoryMainModel(
        cId: '',
        name: ad.categoryName,
        image: '',
      ),
      productModel: ProductModel(pId: '', name: ad.productName, image: ''),
    ),
  );
}

/// Height of one noon grid cell for [gridWidth], sized from the
/// square photo plus the text block at the current (clamped) text
/// scale, so 320px phones and large fonts never overflow.
double noonAdCardExtent(BuildContext context, double gridWidth) {
  final columnWidth = (gridWidth - 24 - 9) / 2;
  final factor =
      (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(0.85, 1.3);
  return columnWidth + 152 + 94 * factor;
}

/// Two-column noon-style ad grid used by home, search, favorites
/// and the product ads list.
class NoonAdGrid extends StatelessWidget {
  const NoonAdGrid({
    super.key,
    required this.ads,
    this.shrinkWrap = false,
    this.physics,
    this.badgeLabelFor,
    this.onCardTap,
  });

  final List<AdsModel> ads;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  /// Optional per-ad badge (e.g. «مطابقة قوية» / «قريب منك»).
  final String? Function(AdsModel ad)? badgeLabelFor;
  final void Function(AdsModel ad)? onCardTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: physics,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 9,
          crossAxisSpacing: 9,
          mainAxisExtent: noonAdCardExtent(context, constraints.maxWidth),
        ),
        itemCount: ads.length,
        itemBuilder: (context, index) => NoonAdCard(
          ad: ads[index],
          badgeLabel: badgeLabelFor?.call(ads[index]),
          onTap: onCardTap == null ? null : () => onCardTap!(ads[index]),
        ),
      ),
    );
  }
}

/// The noon product card, in Baddilha content: square photo with a
/// circular favorite heart and a condition badge, small category,
/// two-line title, the owner's real rating badge, the violet
/// «عاوز يقايضه بـ…» line, city, a highlight chip and a full-width
/// «اطلب مقايضة» button (44px) that opens the real swap-request
/// sheet. Tapping the card opens the ad details.
class NoonAdCard extends StatefulWidget {
  const NoonAdCard({super.key, required this.ad, this.badgeLabel, this.onTap});

  final AdsModel ad;
  final String? badgeLabel;
  final VoidCallback? onTap;

  @override
  State<NoonAdCard> createState() => _NoonAdCardState();
}

class _NoonAdCardState extends State<NoonAdCard> {
  @override
  void initState() {
    super.initState();
    // Real owner rating for the badge; the cubit caches per owner
    // and de-duplicates in-flight loads.
    if (widget.ad.iD != AppSession.userId) {
      final cubit = SwapCubit.get(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cubit.loadUserStats(widget.ad.iD);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ad;
    final l10n = context.l10n;
    final colors = context.colors;
    final factor =
        (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(0.85, 1.3);
    final category = [
      ad.categoryName,
      ad.productName,
    ].where((value) => value.isNotEmpty).join(' · ');
    final wants = ad.swapProductName.isNotEmpty
        ? ad.swapProductName
        : ad.swapCategoryName;
    final badge = ad.cashDifferenceMode == 'pure_swap' ? l10n.quickSwap : null;
    return Semantics(
      button: true,
      label: ad.name,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            widget.onTap?.call();
            openAdDetails(context, ad);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(imageUrl: ad.image, fit: BoxFit.cover),
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: FavoriteButton(ad: ad, circular: true),
                    ),
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      child: ad.isHidden || ad.isSwapped
                          ? Container(
                              constraints: const BoxConstraints(maxWidth: 130),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    ad.isHidden ? colors.error : colors.accent,
                                borderRadius:
                                    const BorderRadiusDirectional.only(
                                  bottomEnd: Radius.circular(10),
                                ),
                              ),
                              child: Text(
                                ad.isHidden
                                    ? l10n.adHiddenByAdmin
                                    : l10n.adSwapped,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textStyles.caption.copyWith(
                                  color: colors.onPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                          : GreenTopBadge(
                              label: widget.badgeLabel ??
                                  conditionLabel(context, ad.condition),
                            ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 15 * factor,
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.caption.copyWith(
                            color: colors.muted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 38 * factor,
                        child: Text(
                          ad.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 18 * factor,
                        child: BlocBuilder<SwapCubit, SwapStates>(
                          builder: (context, state) {
                            final stats =
                                SwapCubit.get(context).userStatsById[ad.iD];
                            if (stats != null && stats.hasRatings) {
                              return Row(
                                children: [
                                  RatingBadge(label: stats.averageLabel),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '(${l10n.ownerSwapsCount(stats.completedSwapsCount)})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          context.textStyles.caption.copyWith(
                                        color: colors.muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }
                            return Text(
                              stats == null
                                  ? l10n.ownerRating
                                  : l10n.noRatingsYet,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.caption.copyWith(
                                color: colors.muted,
                                fontSize: 11,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 38 * factor,
                        child: wants.isEmpty
                            ? const SizedBox.shrink()
                            : Text.rich(
                                TextSpan(
                                  children: [
                                    const TextSpan(text: '⇄ '),
                                    TextSpan(
                                      text: '${l10n.wantsSwapWithShort} ',
                                    ),
                                    TextSpan(text: wants),
                                  ],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.textStyles.body.copyWith(
                                  color: colors.accent,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  height: 1.4,
                                ),
                              ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 15 * factor,
                        child: Text(
                          adLocationLabel(context, ad),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 22,
                        child: badge == null
                            ? const SizedBox.shrink()
                            : Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: QuickSwapBadge(label: badge),
                              ),
                      ),
                      const Spacer(),
                      BlocBuilder<SwapCubit, SwapStates>(
                        builder: (context, state) {
                          final cubit = SwapCubit.get(context);
                          final mine = ad.iD == AppSession.userId;
                          final blocked = cubit.isBlocked(ad.iD);
                          final enabled = !mine &&
                              !ad.isSwapped &&
                              !ad.isHidden &&
                              !blocked;
                          return AppButton.primary(
                            height: 44,
                            label: ad.isHidden
                                ? l10n.adHiddenByAdmin
                                : ad.isSwapped
                                    ? l10n.alreadySwapped
                                    : mine
                                        ? l10n.yourAd
                                        : l10n.requestSwap,
                            onPressed: enabled
                                ? () => showSwapRequestSheet(context, ad)
                                : null,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal-rail noon card («مقترحة لك»): photo with the green
/// top badge and circular heart, a square white swap button over
/// the photo's bottom-end corner, title, the owner's real rating,
/// the violet wants line and the slanted yellow quick-swap ribbon.
class NoonRailAdCard extends StatefulWidget {
  const NoonRailAdCard({super.key, required this.ad, this.badgeLabel});

  final AdsModel ad;
  final String? badgeLabel;

  @override
  State<NoonRailAdCard> createState() => _NoonRailAdCardState();
}

class _NoonRailAdCardState extends State<NoonRailAdCard> {
  @override
  void initState() {
    super.initState();
    if (widget.ad.iD != AppSession.userId) {
      final cubit = SwapCubit.get(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cubit.loadUserStats(widget.ad.iD);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ad;
    final l10n = context.l10n;
    final colors = context.colors;
    final factor =
        (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(0.85, 1.3);
    final wants = ad.swapProductName.isNotEmpty
        ? ad.swapProductName
        : ad.swapCategoryName;
    return Semantics(
      button: true,
      label: ad.name,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openAdDetails(context, ad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(imageUrl: ad.image, fit: BoxFit.cover),
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      child: GreenTopBadge(
                        label: widget.badgeLabel ??
                            conditionLabel(context, ad.condition),
                      ),
                    ),
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: FavoriteButton(ad: ad, circular: true),
                    ),
                    PositionedDirectional(
                      bottom: 8,
                      end: 8,
                      child: BlocBuilder<SwapCubit, SwapStates>(
                        builder: (context, state) {
                          final cubit = SwapCubit.get(context);
                          final enabled = ad.iD != AppSession.userId &&
                              !ad.isSwapped &&
                              !ad.isHidden &&
                              !cubit.isBlocked(ad.iD);
                          return Material(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(10),
                            elevation: 2,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: enabled
                                  ? () => showSwapRequestSheet(context, ad)
                                  : null,
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: AppIcon(
                                  AppAssets.iconSwap,
                                  size: 22,
                                  color: enabled ? colors.accent : colors.muted,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 38 * factor,
                        child: Text(
                          ad.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 18 * factor,
                        child: BlocBuilder<SwapCubit, SwapStates>(
                          builder: (context, state) {
                            final stats =
                                SwapCubit.get(context).userStatsById[ad.iD];
                            if (stats != null && stats.hasRatings) {
                              return Row(
                                children: [
                                  AppIcon(
                                    AppAssets.iconStarFilled,
                                    size: 14,
                                    color: colors.success,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    stats.averageLabel,
                                    style: context.textStyles.caption.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '(${stats.ratingsCount})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          context.textStyles.caption.copyWith(
                                        color: colors.muted,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }
                            return Text(
                              stats == null
                                  ? l10n.ownerRating
                                  : l10n.noRatingsYet,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.caption.copyWith(
                                color: colors.muted,
                                fontSize: 11,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 19 * factor,
                        child: wants.isEmpty
                            ? const SizedBox.shrink()
                            : Text(
                                '⇄ ${l10n.wantsSwapWithShort} $wants',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textStyles.body.copyWith(
                                  color: colors.accent,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                      const Spacer(),
                      SizedBox(
                        height: 22,
                        child: ad.cashDifferenceMode == 'pure_swap'
                            ? Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: QuickSwapBadge(label: l10n.quickSwap),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rail height for [NoonRailAdCard] at the current text scale.
double noonRailCardHeight(BuildContext context) {
  final factor =
      (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(0.85, 1.3);
  return 150 + 18 + 38 * factor + 4 + 18 * factor + 4 + 19 * factor + 22 + 8;
}

/// Bottom sheet to send a swap request for [targetAd]: pick one of
/// my available ads to offer, add an optional message, send. The
/// receiver gets the request in «طلباتي» and a notification.
/// Shared by the noon card button and the ad-details sticky bar.
void showSwapRequestSheet(BuildContext context, AdsModel targetAd) {
  final cubit = SwapCubit.get(context);
  if (cubit.userAds.isEmpty) {
    cubit.getMyAdsData(AppSession.userId);
  }
  AdsModel? offered;
  final messageController = TextEditingController();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final l10n = sheetContext.l10n;
          final myAvailableAds =
              cubit.userAds.where((ad) => ad.isAvailable).toList();
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.chooseYourAd, style: sheetContext.textStyles.title),
                Gaps.h12,
                if (myAvailableAds.isEmpty)
                  Text(
                    l10n.noAdsToOffer,
                    style: sheetContext.textStyles.body.copyWith(
                      color: sheetContext.colors.muted,
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: myAvailableAds.length,
                      separatorBuilder: (_, __) => Gaps.h8,
                      itemBuilder: (context, index) {
                        final ad = myAvailableAds[index];
                        final selected = offered?.adId == ad.adId;
                        return Material(
                          color: selected
                              ? sheetContext.colors.accent.withValues(
                                  alpha: 0.14,
                                )
                              : sheetContext.colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: AppNetworkImage(
                                imageUrl: ad.image,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            ),
                            title: Text(ad.name),
                            subtitle: Text(
                              [
                                ad.categoryName,
                                ad.productName,
                              ].where((value) => value.isNotEmpty).join(' • '),
                            ),
                            trailing: selected
                                ? AppIcon(
                                    AppAssets.iconCheck,
                                    color: sheetContext.colors.accent,
                                  )
                                : null,
                            onTap: () => setSheetState(() => offered = ad),
                          ),
                        );
                      },
                    ),
                  ),
                Gaps.h16,
                AppTextField(
                  controller: messageController,
                  maxLines: 2,
                  hintText: l10n.swapMessageHint,
                ),
                Gaps.h16,
                AppButton.accent(
                  iconPath: AppAssets.iconSwap,
                  label: l10n.sendRequest,
                  isLoading: cubit.swapRequestSending,
                  onPressed: offered == null
                      ? null
                      : () async {
                          final sent = await cubit.sendSwapRequest(
                            targetAd: targetAd,
                            offeredAd: offered!,
                            message: messageController.text,
                          );
                          if (!sheetContext.mounted) return;
                          Navigator.pop(sheetContext);
                          showAppToast(
                            text: sent ? l10n.requestSent : l10n.requestFailed,
                            state: sent
                                ? AppToastState.success
                                : AppToastState.error,
                          );
                        },
                ),
              ],
            ),
          );
        },
      );
    },
  ).whenComplete(messageController.dispose);
}
