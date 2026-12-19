import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:swap_me/core/auth/app_session.dart';
import 'package:swap_me/core/deep_link/ad_link.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/helpers/formatters/app_date_formatter.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/routing/app_paths.dart';
import 'package:swap_me/core/routing/screen_args.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_spacing.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/app_divider.dart';
import 'package:swap_me/core/widgets/buttons/app_button.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';
import 'package:swap_me/core/widgets/images/app_network_image.dart';
import 'package:swap_me/core/widgets/noon_widgets.dart';
import 'package:swap_me/core/widgets/snackbars/app_toast.dart';
import 'package:swap_me/features/ads/data/ad_options.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';
import 'package:swap_me/features/ads/presentation/views/ad_image_view.dart';
import 'package:swap_me/features/ads/presentation/views/ads_search_view.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_card.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_meta_widgets.dart';
import 'package:swap_me/features/ads/presentation/widgets/share_card.dart';
import 'package:swap_me/features/moderation/data/model/moderation_models.dart';
import 'package:swap_me/features/moderation/presentation/widgets/report_sheet.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_state.dart';

/// Ad details in the noon product-page layout: white top bar
/// (back / title / search / heart / share), gallery with dots and
/// thumbnails, rating, the violet swap block, meeting-safety
/// banner, owner row, similar ads, and a sticky bottom bar with
/// «اطلب مقايضة بإعلانك» plus favorite. Every existing flow
/// (share card, report/block, stats, safety tips, distance) stays.
class AdDetailsView extends StatefulWidget {
  const AdDetailsView({super.key});
  static const String routeName = AppPaths.adDetails;

  @override
  State<AdDetailsView> createState() => _AdDetailsViewState();
}

class _AdDetailsViewState extends State<AdDetailsView> {
  int _imageIndex = 0;
  bool _ownerStatsRequested = false;
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ownerStatsRequested) return;
    _ownerStatsRequested = true;
    final screenArgs =
        ModalRoute.of(context)?.settings.arguments as ScreenArgs?;
    final cubit = SwapCubit.get(context);
    // Real owner rating/completed-swaps from the public records.
    cubit.loadUserStats(screenArgs?.adsModel?.iD);
    final ad = screenArgs?.adsModel;
    if (ad != null) {
      // One view per open, other users only (cubit enforces).
      cubit.recordAdView(ad);
      // Local recently-viewed shortcut (any ad, incl. my own).
      cubit.recordRecentlyViewed(ad);
      if (cubit.ads.isEmpty && !cubit.adsLoading) {
        // Similar ads come from the loaded public ads.
        cubit.getAdsData();
      }
      if (ad.iD == AppSession.userId) {
        // Incoming-request count for my own ad stats.
        cubit.getSwapRequestsData();
      } else if (cubit.userAds.isEmpty) {
        // For the approximate distance from my ad's coordinates,
        // when both ads have hand-entered coordinates.
        cubit.getMyAdsData(AppSession.userId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenArgs =
        ModalRoute.of(context)?.settings.arguments as ScreenArgs?;
    final ads = screenArgs?.adsModel;
    if (screenArgs == null || ads == null) {
      return Scaffold(body: Center(child: Text(context.l10n.noData)));
    }
    final l10n = context.l10n;
    final colors = context.colors;
    final mine = ads.iD == AppSession.userId;
    final wants = ads.swapProductName.isNotEmpty
        ? ads.swapProductName
        : ads.swapCategoryName;
    return Scaffold(
      bottomNavigationBar: _stickyBar(context, ads, mine),
      body: Column(
        children: [
          _topBar(context, ads, mine),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _gallery(context, screenArgs, ads),
                if (ads.allImages.length > 1) _thumbnails(ads),
                Container(
                  color: colors.surface,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          ads.categoryName,
                          ads.productName,
                        ].where((value) => value.isNotEmpty).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ads.name,
                        style: context.textStyles.title.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ratingRow(context, ads),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          AppIcon(
                            AppAssets.iconClock,
                            size: 16,
                            color: colors.secondary,
                          ),
                          Gaps.w4,
                          Expanded(
                            child: Text(
                              '${l10n.since} ${AppDateFormatter.daysBetween(DateTime.tryParse(ads.dateTime) ?? DateTime.now(), languageCode: Localizations.localeOf(context).languageCode)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.caption.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          ),
                          AppIcon(
                            AppAssets.iconEye,
                            size: 16,
                            color: colors.muted,
                          ),
                          Gaps.w4,
                          Text(
                            '${ads.viewsCount} ${l10n.viewsLabel}',
                            style: context.textStyles.caption.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                      if (wants.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.wantsSwapWithShort,
                                style: context.textStyles.body.copyWith(
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                wants,
                                style: context.textStyles.headline.copyWith(
                                  color: colors.accent,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _miniChip(
                                    context,
                                    cashDifferenceLabel(context, ads),
                                  ),
                                  _miniChip(context, l10n.notForSale),
                                  _miniChip(
                                    context,
                                    '${l10n.itemCondition}: '
                                    '${conditionLabel(context, ads.condition)}',
                                  ),
                                  if (ads.cashDifferenceMode ==
                                      AdOptions.cashPureSwap)
                                    _miniChip(context, l10n.quickSwap),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _safetyBanner(context, ads),
                      const SizedBox(height: 14),
                      _ownerRow(context, ads, mine),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.mainDetails,
                        style: context.textStyles.title.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Gaps.h12,
                      _detailRow(context, l10n.section, ads.productName),
                      const AppDivider(),
                      _detailRow(context, l10n.subSection, ads.categoryName),
                      const AppDivider(),
                      _detailRow(
                        context,
                        l10n.locationLabel,
                        adLocationLabel(context, ads),
                      ),
                      const AppDivider(),
                      _detailRow(
                        context,
                        l10n.itemCondition,
                        conditionLabel(context, ads.condition),
                      ),
                      const AppDivider(),
                      _detailRow(
                        context,
                        l10n.cashDifference,
                        cashDifferenceLabel(context, ads),
                      ),
                      if (ads.hasCoordinates) ...[
                        const AppDivider(),
                        _detailRow(
                          context,
                          l10n.adCoordinates,
                          '${ads.latitude}, ${ads.longitude}',
                        ),
                      ],
                      BlocBuilder<SwapCubit, SwapStates>(
                        builder: (context, state) {
                          final distance = _distanceFromMyAd(context, ads);
                          if (distance == null) {
                            return const SizedBox.shrink();
                          }
                          return Column(
                            children: [
                              const AppDivider(),
                              _detailRow(
                                context,
                                l10n.locationLabel,
                                l10n.approxDistanceFromYourAd(
                                  distance.toStringAsFixed(1),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const AppDivider(padding: 6),
                      Text(
                        l10n.description,
                        style: context.textStyles.body.copyWith(
                          color: colors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(ads.desc, style: context.textStyles.body),
                      if (mine) ...[
                        Gaps.h16,
                        Row(
                          children: [
                            AppIcon(
                              AppAssets.iconStats,
                              size: 20,
                              color: colors.accent,
                            ),
                            Gaps.w8,
                            Text(
                              l10n.adStats,
                              style: context.textStyles.title.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        Gaps.h12,
                        BlocBuilder<SwapCubit, SwapStates>(
                          builder: (context, state) => AdStatsRow(
                            ad: ads,
                            incomingRequestsCount: SwapCubit.get(context)
                                .incomingRequestsCountForAd(ads.adId),
                          ),
                        ),
                        Gaps.h8,
                        Text(
                          l10n.adStatsNote,
                          style: context.textStyles.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                      Gaps.h16,
                      AdMetaChips(ad: ads),
                      Gaps.h12,
                      AdStatusChip(ad: ads),
                      if (ads.isHidden) ...[
                        Gaps.h12,
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              AppIcon(
                                AppAssets.iconEyeOff,
                                color: colors.error,
                              ),
                              Gaps.w8,
                              Expanded(
                                child: Text(
                                  l10n.adHiddenNote,
                                  style: context.textStyles.body,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      BlocBuilder<SwapCubit, SwapStates>(
                        builder: (context, state) {
                          final blockedOwner =
                              SwapCubit.get(context).isBlocked(ads.iD);
                          if (!blockedOwner || mine) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              l10n.swapBlockedNote,
                              style: context.textStyles.body.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                BlocBuilder<SwapCubit, SwapStates>(
                  builder: (context, state) {
                    final similar = SwapCubit.get(context)
                        .visibleAds
                        .where(
                          (ad) =>
                              ad.adId != ads.adId &&
                              ad.isAvailable &&
                              (ad.categoryName == ads.categoryName ||
                                  ad.productName == ads.productName),
                        )
                        .take(4)
                        .toList();
                    if (similar.isEmpty) return const SizedBox(height: 24);
                    return Column(
                      children: [
                        NoonSectionHeader(
                          title: l10n.similarAds,
                          onViewAll: () {
                            final cubit = SwapCubit.get(context);
                            cubit.setAdsCategoryFilter(
                              ads.categoryName.isEmpty
                                  ? null
                                  : ads.categoryName,
                            );
                            Navigator.pushNamed(
                              context,
                              AdsSearchView.routeName,
                            );
                          },
                        ),
                        NoonAdGrid(
                          ads: similar,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                        ),
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, AdsModel ads, bool mine) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Container(
      color: colors.surface,
      padding: EdgeInsets.fromLTRB(
        8,
        MediaQuery.paddingOf(context).top + 6,
        8,
        6,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.back,
            onPressed: () => Navigator.maybePop(context),
            icon: AppIcon(AppAssets.iconBack, color: colors.onSurface),
          ),
          Expanded(
            child: Text(
              l10n.adDetailsTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.body.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.searchAds,
            onPressed: () =>
                Navigator.pushNamed(context, AdsSearchView.routeName),
            icon: AppIcon(AppAssets.iconSearch, color: colors.onSurface),
          ),
          FavoriteButton(ad: ads),
          IconButton(
            tooltip: l10n.shareAd,
            onPressed:
                ads.adId.isEmpty ? null : () => _showShareSheet(context, ads),
            icon: AppIcon(AppAssets.iconShare, color: colors.onSurface),
          ),
          if (!mine)
            IconButton(
              tooltip: l10n.moreActions,
              onPressed: () => _showAdActionsSheet(context, ads),
              icon: AppIcon(AppAssets.iconMore, color: colors.onSurface),
            ),
        ],
      ),
    );
  }

  Widget _gallery(
    BuildContext context,
    ScreenArgs screenArgs,
    AdsModel ads,
  ) {
    final colors = context.colors;
    final images = ads.allImages;
    return Container(
      color: colors.surface,
      child: AspectRatio(
        aspectRatio: 1.05,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (images.isEmpty)
              const AppNetworkImage(imageUrl: '', fit: BoxFit.cover)
            else
              PageView.builder(
                controller: _pageController,
                itemCount: images.length,
                onPageChanged: (index) => setState(() => _imageIndex = index),
                itemBuilder: (context, index) => InkWell(
                  onTap: () => Navigator.pushNamed(
                    context,
                    AdImageView.routeName,
                    arguments: ScreenArgs(
                      adsModel: ads,
                      productModel: screenArgs.productModel,
                      categoryMainModel: screenArgs.categoryMainModel,
                      imageIndex: index,
                    ),
                  ),
                  child: AppNetworkImage(
                    imageUrl: images[index],
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.navy,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  conditionLabel(context, ads.condition),
                  style: context.textStyles.caption.copyWith(
                    color: colors.onPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (images.length > 1) ...[
              PositionedDirectional(
                bottom: 10,
                start: 0,
                end: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < images.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: i == _imageIndex ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color:
                              i == _imageIndex ? colors.primary : colors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
              PositionedDirectional(
                bottom: 10,
                end: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.navy.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_imageIndex + 1}/${images.length}',
                    style: context.textStyles.caption.copyWith(
                      color: colors.onPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _thumbnails(AdsModel ads) {
    final colors = context.colors;
    return Container(
      color: colors.surface,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: ads.allImages.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) => InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            ),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: index == _imageIndex ? colors.primary : colors.border,
                  width: 2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: AppNetworkImage(
                imageUrl: ads.allImages[index],
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ratingRow(BuildContext context, AdsModel ads) {
    final l10n = context.l10n;
    return BlocBuilder<SwapCubit, SwapStates>(
      builder: (context, state) {
        final stats = SwapCubit.get(context).userStatsById[ads.iD];
        if (stats == null) {
          return Text(
            l10n.ownerRating,
            style: context.textStyles.caption.copyWith(
              color: context.colors.muted,
            ),
          );
        }
        return Row(
          children: [
            if (stats.hasRatings) ...[
              RatingBadge(label: stats.averageLabel),
              Gaps.w8,
            ],
            Expanded(
              child: Text(
                stats.hasRatings
                    ? '${l10n.ownerRating} '
                        '(${l10n.ownerSwapsCount(stats.completedSwapsCount)})'
                    : '${l10n.noRatingsYet} · '
                        '${l10n.ownerSwapsCount(stats.completedSwapsCount)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.caption.copyWith(
                  color: context.colors.muted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _safetyBanner(BuildContext context, AdsModel ads) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                AppAssets.iconLocation,
                size: 18,
                color: colors.primary,
              ),
              Gaps.w8,
              Expanded(
                child: Text(
                  l10n.meetingSafetyBanner(adLocationLabel(context, ads)),
                  style: context.textStyles.body.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(AppAssets.iconShield, size: 18, color: colors.accent),
              Gaps.w8,
              Expanded(
                child: Text(
                  '${l10n.safetyTipsTitle}: ${l10n.safetyTipInspect}. '
                  '${l10n.safetyTipNoAdvancePayment}.',
                  style: context.textStyles.body.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ownerRow(BuildContext context, AdsModel ads, bool mine) {
    final l10n = context.l10n;
    final colors = context.colors;
    // Other users' profile documents are owner-only in the rules,
    // so the owner's name is honestly not shown; my own ad shows
    // my real name. Rating/completed swaps are public records.
    final name = mine
        ? (SwapCubit.get(context).userModel?.fullName ?? l10n.yourAd)
        : l10n.adOwner;
    return Container(
      padding: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [colors.primary, colors.accent],
              ),
            ),
            child: Text(
              name.isEmpty ? '؟' : name.characters.first,
              style: context.textStyles.title.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Gaps.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.body.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                BlocBuilder<SwapCubit, SwapStates>(
                  builder: (context, state) {
                    final stats = SwapCubit.get(context).userStatsById[ads.iD];
                    return Text(
                      stats == null
                          ? l10n.ownerRating
                          : '${stats.hasRatings ? '${stats.averageLabel} · ' : ''}'
                              '${l10n.ownerSwapsCount(stats.completedSwapsCount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniChip(BuildContext context, String label) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: context.textStyles.caption.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _stickyBar(BuildContext context, AdsModel ads, bool mine) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: BlocBuilder<SwapCubit, SwapStates>(
            builder: (context, state) {
              final blocked = SwapCubit.get(context).isBlocked(ads.iD);
              final enabled =
                  !mine && !ads.isSwapped && !ads.isHidden && !blocked;
              return Row(
                children: [
                  Expanded(
                    child: AppButton.primary(
                      height: 48,
                      label: ads.isHidden
                          ? l10n.adHiddenByAdmin
                          : ads.isSwapped
                              ? l10n.alreadySwapped
                              : mine
                                  ? l10n.yourAd
                                  : l10n.requestSwapWithYourAd,
                      onPressed: enabled
                          ? () => showSwapRequestSheet(context, ads)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 52,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: colors.border, width: 1.5),
                    ),
                    child: FavoriteButton(ad: ads),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

Widget _detailRow(BuildContext context, String label, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 110,
        child: Text(
          label,
          style: context.textStyles.body.copyWith(
            color: context.colors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: context.textStyles.body.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

/// Approximate distance from one of my own ads with coordinates to
/// [ad], only when both sides really have hand-entered coordinates.
double? _distanceFromMyAd(BuildContext context, AdsModel ad) {
  if (!ad.hasCoordinates || ad.iD == AppSession.userId) return null;
  for (final mine in SwapCubit.get(context).userAds) {
    final distance = AdOptions.approximateDistanceKm(
      mine.latitude,
      mine.longitude,
      ad.latitude,
      ad.longitude,
    );
    if (distance != null) return distance;
  }
  return null;
}

/// Phase E share sheet: share the ad (localized text + landing
/// link `?ad=<id>`) through the system share sheet via share_plus,
/// or copy the same link. The link opens the landing page, whose
/// shared-ad banner bridges into the app (`baddilha://ad/<id>`).
void _showShareSheet(BuildContext context, AdsModel ad) {
  final l10n = context.l10n;
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.shareAd, style: sheetContext.textStyles.title),
              Gaps.h12,
              ListTile(
                leading: AppIcon(
                  AppAssets.iconShare,
                  color: sheetContext.colors.accent,
                ),
                title: Text(l10n.shareAd),
                subtitle: Text(AdLink.landingUrl(ad.adId)),
                onTap: () async {
                  // Identity image + deep link (never plain text alone);
                  // falls back to text+link if capture fails.
                  final png = await captureShareCardPng(context, ad);
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  try {
                    await SharePlus.instance.share(
                      ShareParams(
                        files: png == null
                            ? null
                            : [
                                XFile.fromData(
                                  png,
                                  name: 'baddilha-ad.png',
                                  mimeType: 'image/png',
                                ),
                              ],
                        text: AdLink.shareText(ad, isArabic: isArabic),
                        subject: AdLink.shareSubject(ad, isArabic: isArabic),
                      ),
                    );
                  } catch (_) {
                    showAppToast(
                      text: l10n.shareFailed,
                      state: AppToastState.error,
                    );
                  }
                },
              ),
              ListTile(
                leading: AppIcon(
                  AppAssets.iconBookmark,
                  color: sheetContext.colors.accent,
                ),
                title: Text(l10n.copyAdLink),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: AdLink.landingUrl(ad.adId)),
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  showAppToast(
                    text: l10n.adLinkCopied,
                    state: AppToastState.success,
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Phase C actions for someone else's ad: report the ad, report
/// its owner, or block/unblock the owner. Blocking hides their ads
/// and requests from me and stops swap requests between us.
void _showAdActionsSheet(BuildContext context, AdsModel ad) {
  final cubit = SwapCubit.get(context);
  // The owner's name is not readable (profiles are owner-only), so
  // reports/blocks snapshot no invented name for them.
  const ownerName = '';
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      final blocked = cubit.isBlocked(ad.iD);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.moreActions, style: sheetContext.textStyles.title),
            Gaps.h12,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppIcon(
                AppAssets.iconFlag,
                color: sheetContext.colors.error,
              ),
              title: Text(l10n.reportAd),
              onTap: () {
                Navigator.pop(sheetContext);
                showReportSheet(
                  context,
                  targetType: ReportTargetType.ad,
                  targetId: ad.adId,
                  targetOwnerId: ad.iD,
                  targetTitle: ad.name,
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppIcon(
                AppAssets.iconFlag,
                color: sheetContext.colors.error,
              ),
              title: Text(l10n.reportUser),
              onTap: () {
                Navigator.pop(sheetContext);
                showReportSheet(
                  context,
                  targetType: ReportTargetType.user,
                  targetId: ad.iD,
                  targetOwnerId: ad.iD,
                  targetTitle: ownerName,
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppIcon(
                AppAssets.iconBan,
                color: sheetContext.colors.accent,
              ),
              title: Text(blocked ? l10n.unblockUser : l10n.blockUser),
              onTap: () async {
                Navigator.pop(sheetContext);
                if (blocked) {
                  final done = await cubit.unblockUser(ad.iD);
                  if (!context.mounted) return;
                  showAppToast(
                    text: done ? l10n.userUnblocked : l10n.somethingWentWrong,
                    state: done ? AppToastState.success : AppToastState.error,
                  );
                  return;
                }
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(l10n.blockConfirmTitle),
                    content: Text(l10n.blockConfirmBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: Text(l10n.cancel),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: Text(
                          l10n.blockUser,
                          style: TextStyle(
                            color: dialogContext.colors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                final done = await cubit.blockUser(
                  uid: ad.iD,
                  name: ownerName,
                );
                if (!context.mounted) return;
                showAppToast(
                  text: done ? l10n.userBlocked : l10n.somethingWentWrong,
                  state: done ? AppToastState.success : AppToastState.error,
                );
              },
            ),
          ],
        ),
      );
    },
  );
}
