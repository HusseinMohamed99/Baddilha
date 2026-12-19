import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:swap_me/core/auth/app_session.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/routing/app_paths.dart';
import 'package:swap_me/core/routing/screen_args.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';
import 'package:swap_me/core/widgets/images/app_logo.dart';
import 'package:swap_me/core/widgets/images/app_network_image.dart';
import 'package:swap_me/core/widgets/loaders/app_shimmer_list.dart';
import 'package:swap_me/core/widgets/noon_widgets.dart';
import 'package:swap_me/core/widgets/states/app_state_view.dart';
import 'package:swap_me/features/ads/data/ad_options.dart';
import 'package:swap_me/features/ads/data/discovery.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';
import 'package:swap_me/features/ads/presentation/views/add_ad_view.dart';
import 'package:swap_me/features/ads/presentation/views/ads_search_view.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_card.dart';
import 'package:swap_me/features/catalog/data/model/category_model.dart';
import 'package:swap_me/features/catalog/presentation/views/product_view.dart';
import 'package:swap_me/features/matching/presentation/views/matches_view.dart';
import 'package:swap_me/features/notifications/presentation/views/notifications_view.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_state.dart';

/// Which real feed the home grid is showing, chosen from the noon
/// header tabs. Triple swaps live on their own screen, so that tab
/// navigates instead of switching the feed.
enum _HomeFeed { all, matches, near }

/// Home in the approved noon layout, Baddilha identity: navy header
/// band (logo, location, white search, underlined tabs), category
/// circles, gradient banner, then two-column noon ad grids —
/// latest ads, matches for you, near you — with a floating
/// sort/filter pill that opens the real search filters.
class HomeView extends StatefulWidget {
  const HomeView({super.key});
  static const String routeName = AppPaths.home;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  _HomeFeed _feed = _HomeFeed.all;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SwapCubit, SwapStates>(
      listener: (context, state) {},
      builder: (context, state) {
        final cubit = SwapCubit.get(context);
        return Column(
          children: [
            _NoonHeader(
              feed: _feed,
              onFeedChanged: (feed) => setState(() => _feed = feed),
            ),
            Expanded(
              child: Stack(
                children: [
                  _body(context, cubit),
                  PositionedDirectional(
                    bottom: 14,
                    start: 0,
                    end: 0,
                    child: Center(
                      child: Material(
                        color: context.colors.navy,
                        borderRadius: BorderRadius.circular(24),
                        elevation: 6,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => Navigator.pushNamed(
                            context,
                            AdsSearchView.routeName,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 12,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon(
                                  AppAssets.iconSettings,
                                  size: 18,
                                  color: context.colors.onPrimary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  context.l10n.sortFilter,
                                  style: context.textStyles.caption.copyWith(
                                    color: context.colors.onPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context, SwapCubit cubit) {
    final l10n = context.l10n;
    if (cubit.categoriesLoading && cubit.category.isEmpty) {
      return const AppShimmerList();
    }
    if (cubit.categoriesError != null && cubit.category.isEmpty) {
      return AppErrorView(onRetry: cubit.getCategoryData);
    }
    final latest = AdsSorting.sort(
      cubit.visibleAds.where((ad) => ad.isAvailable).toList(),
      AdsSort.newest,
    );
    final matchAds = <AdsModel>[];
    final seenMatchIds = <String>{};
    for (final match in cubit.smartMatches) {
      if (seenMatchIds.add(match.theirAd.adId)) matchAds.add(match.theirAd);
    }
    final myCityIds = cubit.userAds
        .map((ad) => ad.cityId)
        .where((cityId) => cityId.isNotEmpty)
        .toSet();
    final nearAds = latest
        .where(
          (ad) =>
              ad.iD != AppSession.userId &&
              ((cubit.adsCityFilter != null &&
                      ad.cityId == cubit.adsCityFilter) ||
                  (cubit.adsCityFilter == null &&
                      myCityIds.contains(ad.cityId))),
        )
        .toList();
    final recentlyViewed = cubit.recentlyViewedAds;

    return RefreshIndicator(
      onRefresh: () async {
        await cubit.getAdsData();
        await cubit.getCategoryData();
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 76),
        children: [
          if (cubit.category.isNotEmpty) _CategoryCircles(cubit: cubit),
          const _SwapBanner(),
          if (_feed == _HomeFeed.all) ...[
            NoonSectionHeader(
              title: l10n.latestAds,
              onViewAll: () =>
                  Navigator.pushNamed(context, AdsSearchView.routeName),
            ),
            if (cubit.adsLoading && latest.isEmpty)
              const AppShimmerList(itemCount: 3)
            else if (cubit.adsError != null && latest.isEmpty)
              AppErrorView(onRetry: cubit.getAdsData)
            else if (latest.isEmpty)
              AppEmptyView(
                iconPath: AppAssets.iconAdsBox,
                title: l10n.noAdsYet,
              )
            else
              NoonAdGrid(
                ads: latest.take(20).toList(),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                badgeLabelFor: (ad) =>
                    myCityIds.contains(ad.cityId) && ad.iD != AppSession.userId
                        ? l10n.nearYou
                        : null,
              ),
            if (matchAds.isNotEmpty) ...[
              NoonSectionHeader(
                title: l10n.matchesForYou,
                onViewAll: () =>
                    Navigator.pushNamed(context, MatchesView.routeName),
              ),
              NoonAdGrid(
                ads: matchAds.take(4).toList(),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                badgeLabelFor: (_) => l10n.strongMatch,
              ),
            ],
            if (recentlyViewed.isNotEmpty) ...[
              NoonSectionHeader(title: l10n.recentlyViewed),
              SizedBox(
                height: noonAdCardExtent(context, 344),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: recentlyViewed.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 9),
                  itemBuilder: (context, index) => SizedBox(
                    width: 160,
                    child: NoonAdCard(ad: recentlyViewed[index]),
                  ),
                ),
              ),
            ],
          ] else if (_feed == _HomeFeed.matches) ...[
            NoonSectionHeader(
              title: l10n.matchesForYou,
              onViewAll: () =>
                  Navigator.pushNamed(context, MatchesView.routeName),
            ),
            if (matchAds.isEmpty)
              AppEmptyView(
                iconPath: AppAssets.iconMatch,
                title: l10n.noMatchesYet,
                body: l10n.noMatchesBody,
              )
            else
              NoonAdGrid(
                ads: matchAds,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                badgeLabelFor: (_) => l10n.strongMatch,
              ),
          ] else ...[
            NoonSectionHeader(title: l10n.nearYou),
            if (nearAds.isEmpty)
              AppEmptyView(
                iconPath: AppAssets.iconLocation,
                title: l10n.noNearAdsYet,
                body: l10n.noNearAdsBody,
              )
            else
              NoonAdGrid(
                ads: nearAds,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                badgeLabelFor: (_) => l10n.nearYou,
              ),
          ],
        ],
      ),
    );
  }
}

/// Navy noon header: logo + brand + slogan, location (real city
/// filter), notifications bell with its real unread badge, the
/// white search bar, and the underlined feed tabs.
class _NoonHeader extends StatelessWidget {
  const _NoonHeader({required this.feed, required this.onFeedChanged});

  final _HomeFeed feed;
  final ValueChanged<_HomeFeed> onFeedChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final cubit = SwapCubit.get(context);
    final myCityId = cubit.userAds
        .map((ad) => ad.cityId)
        .firstWhere((cityId) => cityId.isNotEmpty, orElse: () => '');
    final locationId = cubit.adsCityFilter ?? myCityId;
    final locationLabel = locationId.isEmpty
        ? l10n.allEgypt
        : AdOptions.cityLabel(
            locationId,
            Localizations.localeOf(context).languageCode,
          );
    return Container(
      color: colors.navy,
      padding: EdgeInsets.fromLTRB(
        14,
        MediaQuery.paddingOf(context).top + 8,
        14,
        0,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const AppLogo(size: 40, radius: 11),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.title.copyWith(
                        color: colors.onPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    Text(
                      l10n.brandSlogan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.caption.copyWith(
                        color: colors.secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _showCityPicker(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        l10n.swapIn,
                        style: context.textStyles.caption.copyWith(
                          color: colors.secondary,
                          fontSize: 11,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            locationLabel,
                            style: context.textStyles.caption.copyWith(
                              color: colors.onPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          AppIcon(
                            AppAssets.iconChevronDown,
                            size: 14,
                            color: colors.onPrimary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.notifications,
                onPressed: () =>
                    Navigator.pushNamed(context, NotificationsView.routeName),
                icon: Badge(
                  isLabelVisible: cubit.unreadNotificationsCount > 0,
                  label: Text('${cubit.unreadNotificationsCount}'),
                  child: AppIcon(
                    AppAssets.iconBell,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () =>
                  Navigator.pushNamed(context, AdsSearchView.routeName),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    AppIcon(AppAssets.iconSearch, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.searchWhat,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.body.copyWith(
                          color: colors.muted,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _tab(context, l10n.appTitle, feed == _HomeFeed.all,
                    () => onFeedChanged(_HomeFeed.all)),
                _tab(context, l10n.matchesForYou, feed == _HomeFeed.matches,
                    () => onFeedChanged(_HomeFeed.matches)),
                _tab(
                  context,
                  l10n.tripleSwapTab,
                  false,
                  () => Navigator.pushNamed(context, MatchesView.routeName),
                ),
                _tab(context, l10n.nearYou, feed == _HomeFeed.near,
                    () => onFeedChanged(_HomeFeed.near)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(2, 8, 2, 7),
        margin: const EdgeInsetsDirectional.only(end: 22),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? colors.accent : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: context.textStyles.body.copyWith(
            color: selected ? colors.onPrimary : colors.secondary,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  /// Real city filter: choosing a city sets the same filter the
  /// search screen uses and switches the feed to «قريب منك».
  void _showCityPicker(BuildContext context) {
    final cubit = SwapCubit.get(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: AppIcon(
                  AppAssets.iconLocation,
                  color: sheetContext.colors.accent,
                ),
                title: Text(sheetContext.l10n.allCities),
                trailing: cubit.adsCityFilter == null
                    ? AppIcon(
                        AppAssets.iconCheck,
                        color: sheetContext.colors.accent,
                      )
                    : null,
                onTap: () {
                  cubit.setAdsCityFilter(null);
                  onFeedChanged(_HomeFeed.all);
                  Navigator.pop(sheetContext);
                },
              ),
              for (final city in AdOptions.cities)
                ListTile(
                  leading: AppIcon(
                    AppAssets.iconLocation,
                    color: sheetContext.colors.muted,
                  ),
                  title: Text(
                    languageCode == 'ar' ? city.nameAr : city.nameEn,
                  ),
                  trailing: cubit.adsCityFilter == city.id
                      ? AppIcon(
                          AppAssets.iconCheck,
                          color: sheetContext.colors.accent,
                        )
                      : null,
                  onTap: () {
                    cubit.setAdsCityFilter(city.id);
                    onFeedChanged(_HomeFeed.near);
                    Navigator.pop(sheetContext);
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Horizontal category circles with each category's real image.
class _CategoryCircles extends StatelessWidget {
  const _CategoryCircles({required this.cubit});

  final SwapCubit cubit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      color: colors.surface,
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
      child: SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: cubit.category.length,
          separatorBuilder: (_, __) => const SizedBox(width: 16),
          itemBuilder: (context, index) {
            final category = cubit.category[index];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                cubit.getProductData(category.cId);
                Navigator.pushNamed(
                  context,
                  ProductView.routeName,
                  arguments: ScreenArgs(categoryMainModel: category),
                );
              },
              child: SizedBox(
                width: 58,
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: colors.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.border, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: category.image.isEmpty
                          ? AppIcon(
                              AppAssets.iconCategories,
                              color: colors.accent,
                            )
                          : AppNetworkImage(
                              imageUrl: category.image,
                              fit: BoxFit.cover,
                            ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: context.textStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Gradient offers banner; its call to action publishes a real ad.
class _SwapBanner extends StatelessWidget {
  const _SwapBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [colors.primary, colors.accent],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.bannerTitle,
                  style: context.textStyles.headline.copyWith(
                    color: colors.onPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              AppIcon(
                AppAssets.iconSwap,
                size: 30,
                color: colors.onPrimary,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            l10n.bannerBody,
            style: context.textStyles.caption.copyWith(
              color: colors.onPrimary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                final cubit = SwapCubit.get(context);
                cubit.getDataPro();
                cubit.getCategoryData();
                Navigator.pushNamed(context, AddAdView.routeName);
              },
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                alignment: Alignment.center,
                child: Text(
                  l10n.startSwapping,
                  style: context.textStyles.caption.copyWith(
                    color: colors.navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Categories tab: the full category grid (the old home content),
/// under a navy band, opening each category's real products.
class CategoriesView extends StatelessWidget {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SwapCubit, SwapStates>(
      builder: (context, state) {
        final cubit = SwapCubit.get(context);
        return Column(
          children: [
            NoonHeaderBand(title: context.l10n.navCategories),
            Expanded(
              child: cubit.categoriesLoading && cubit.category.isEmpty
                  ? const AppShimmerList()
                  : cubit.categoriesError != null && cubit.category.isEmpty
                      ? AppErrorView(onRetry: cubit.getCategoryData)
                      : cubit.category.isEmpty
                          ? AppEmptyView(
                              iconPath: AppAssets.iconCategories,
                              title: context.l10n.noCategoriesYet,
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(12),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 0.92,
                              ),
                              itemCount: cubit.category.length,
                              itemBuilder: (context, index) => CategoryItem(
                                categoryMainModel: cubit.category[index],
                              ),
                            ),
            ),
          ],
        );
      },
    );
  }
}

class CategoryItem extends StatelessWidget {
  const CategoryItem({super.key, required this.categoryMainModel});

  final CategoryMainModel categoryMainModel;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          SwapCubit.get(context).getProductData(categoryMainModel.cId);
          Navigator.pushNamed(
            context,
            ProductView.routeName,
            arguments: ScreenArgs(categoryMainModel: categoryMainModel),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppNetworkImage(
                imageUrl: categoryMainModel.image,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      categoryMainModel.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.title,
                    ),
                  ),
                  AppIcon(
                    AppAssets.iconSwap,
                    size: 22,
                    color: context.colors.accent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
