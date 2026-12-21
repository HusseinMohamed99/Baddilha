import 'dart:async';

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
import 'package:swap_me/core/widgets/images/app_network_image.dart';
import 'package:swap_me/core/widgets/loaders/app_shimmer_list.dart';
import 'package:swap_me/core/widgets/noon_widgets.dart';
import 'package:swap_me/core/widgets/states/app_state_view.dart';
import 'package:swap_me/features/ads/data/ad_options.dart';
import 'package:swap_me/features/ads/data/discovery.dart';
import 'package:swap_me/features/ads/data/model/ads_model.dart';
import 'package:swap_me/features/ads/presentation/views/add_ad_view.dart';
import 'package:swap_me/features/ads/presentation/views/ads_search_view.dart';
import 'package:swap_me/features/ads/presentation/views/favorites_view.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_card.dart';
import 'package:swap_me/features/ads/presentation/widgets/ad_meta_widgets.dart';
import 'package:swap_me/features/catalog/data/model/category_model.dart';
import 'package:swap_me/features/catalog/presentation/views/product_view.dart';
import 'package:swap_me/features/matching/presentation/views/matches_view.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_state.dart';

/// Home in Hussein's noon update, adapted to barter in Baddilha's
/// navy/blue/violet identity: white «المنزل» header with the real
/// city line and a favorites heart, white rounded search with a
/// rotating hint and camera, a rounded offer strip, a big banner
/// carousel peeking the next banner with an Ad badge, then the
/// swap sections. Every element opens a real screen or filter.
class HomeView extends StatelessWidget {
  const HomeView({super.key});
  static const String routeName = AppPaths.home;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SwapCubit, SwapStates>(
      listener: (context, state) {},
      builder: (context, state) {
        final cubit = SwapCubit.get(context);
        return Column(
          children: [
            const _WhiteHeader(),
            Expanded(child: _body(context, cubit)),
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
    final myCityIds = cubit.userAds
        .map((ad) => ad.cityId)
        .where((cityId) => cityId.isNotEmpty)
        .toSet();
    // «مقترحة لك»: real engagement ranking, favorites weighted
    // above views; nothing invented when counters are still zero
    // (newest first breaks ties).
    final suggested = [...latest]..sort((a, b) {
        final scoreA = a.favoritesCount * 3 + a.viewsCount;
        final scoreB = b.favoritesCount * 3 + b.viewsCount;
        return scoreB.compareTo(scoreA);
      });

    return RefreshIndicator(
      onRefresh: () async {
        await cubit.getAdsData();
        await cubit.getCategoryData();
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _OfferStrip(),
          const _BannerCarousel(),
          if (cubit.category.isNotEmpty) ...[
            NoonSectionHeader(title: l10n.swapByCategory),
            _CategoryTiles(cubit: cubit),
          ],
          if (suggested.isNotEmpty) ...[
            NoonSectionHeader(
              title: l10n.suggestedForYou,
              onViewAll: () =>
                  Navigator.pushNamed(context, AdsSearchView.routeName),
            ),
            SizedBox(
              height: noonRailCardHeight(context),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: suggested.length,
                separatorBuilder: (_, __) => const SizedBox(width: 9),
                itemBuilder: (context, index) => SizedBox(
                  width: 168,
                  child: NoonRailAdCard(
                    ad: suggested[index],
                    badgeLabel: l10n.mostSwapped,
                  ),
                ),
              ),
            ),
          ],
          if (cubit.adsLoading && latest.isEmpty)
            const AppShimmerList(itemCount: 3)
          else if (cubit.adsError != null && latest.isEmpty)
            AppErrorView(onRetry: cubit.getAdsData)
          else if (latest.isEmpty)
            AppEmptyView(
              iconPath: AppAssets.iconAdsBox,
              title: l10n.noAdsYet,
            ),
          if (latest.isNotEmpty) ...[
            NoonSectionHeader(
              title: l10n.latestAds,
              onViewAll: () =>
                  Navigator.pushNamed(context, AdsSearchView.routeName),
            ),
            NoonAdGrid(
              ads: latest.take(20).toList(),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              badgeLabelFor: (ad) =>
                  myCityIds.contains(ad.cityId) && ad.iD != AppSession.userId
                      ? l10n.nearYou
                      : null,
            ),
          ],
        ],
      ),
    );
  }
}

/// White noon header: home icon + «المنزل» + chevron, red heart to
/// favorites, the real city line (opens the city filter), and the
/// white rounded search bar with rotating hint, divider and camera.
class _WhiteHeader extends StatefulWidget {
  const _WhiteHeader();

  @override
  State<_WhiteHeader> createState() => _WhiteHeaderState();
}

class _WhiteHeaderState extends State<_WhiteHeader> {
  Timer? _hintTimer;
  int _hintIndex = 0;

  @override
  void initState() {
    super.initState();
    _hintTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() => _hintIndex = (_hintIndex + 1) % 4);
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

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
    final hints = [
      l10n.searchHint1,
      l10n.searchHint2,
      l10n.searchHint3,
      l10n.searchHint4,
    ];
    return Container(
      color: colors.surface,
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 10,
        16,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: () => _showCityPicker(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        AppAssets.iconHome,
                        size: 26,
                        color: colors.onSurface,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.homePlace,
                        style: context.textStyles.headline.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      AppIcon(
                        AppAssets.iconChevronDown,
                        size: 20,
                        color: colors.onSurface,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.favorites,
                onPressed: () =>
                    Navigator.pushNamed(context, FavoritesView.routeName),
                icon: AppIcon(
                  AppAssets.iconHeart,
                  size: 27,
                  color: colors.error,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: () => _showCityPicker(context),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                l10n.nearSwapsLine(locationLabel),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
          Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  Navigator.pushNamed(context, AdsSearchView.routeName),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    AppIcon(AppAssets.iconSearch, color: colors.onSurface),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        child: Align(
                          key: ValueKey(_hintIndex),
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            hints[_hintIndex],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.body.copyWith(
                              color: colors.muted,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      color: colors.border,
                    ),
                    IconButton(
                      tooltip: l10n.addAd,
                      onPressed: () {
                        final cubit = SwapCubit.get(context);
                        cubit.getDataPro();
                        cubit.getCategoryData();
                        Navigator.pushNamed(context, AddAdView.routeName);
                      },
                      icon: AppIcon(
                        AppAssets.iconCamera,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Real city filter, same one the search screen uses.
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

/// Rounded offer strip under the search, like noon's promo pill;
/// tapping it publishes a real ad.
class _OfferStrip extends StatelessWidget {
  const _OfferStrip();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          colors: [colors.primary, colors.accent],
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            final cubit = SwapCubit.get(context);
            cubit.getDataPro();
            cubit.getCategoryData();
            Navigator.pushNamed(context, AddAdView.routeName);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                AppIcon(
                  AppAssets.iconSwap,
                  size: 24,
                  color: colors.onPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.offerStrip,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.body.copyWith(
                          color: colors.onPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        l10n.offerStripBody,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.caption.copyWith(
                          color: colors.onPrimary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Big banner carousel: each banner peeks the next one, carries an
/// Ad badge, auto-advances and opens a real destination.
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel();

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final PageController _controller = PageController(viewportFraction: 0.86);
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_page + 1) % 3;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final banners = [
      (l10n.banner1Title, l10n.banner1Body, [colors.navy, colors.primary]),
      (l10n.banner2Title, l10n.banner2Body, [colors.accent, colors.primary]),
      (l10n.banner3Title, l10n.banner3Body, [colors.primary, colors.secondary]),
    ];
    return SizedBox(
      height: 178,
      child: PageView.builder(
        controller: _controller,
        itemCount: banners.length,
        onPageChanged: (index) => setState(() => _page = index),
        itemBuilder: (context, index) {
          final (title, body, gradient) = banners[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Material(
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  if (index == 2) {
                    Navigator.pushNamed(context, MatchesView.routeName);
                  } else if (index == 1) {
                    final cubit = SwapCubit.get(context);
                    cubit.getDataPro();
                    cubit.getCategoryData();
                    Navigator.pushNamed(context, AddAdView.routeName);
                  } else {
                    Navigator.pushNamed(context, AdsSearchView.routeName);
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradient,
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Stack(
                    children: [
                      PositionedDirectional(
                        end: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.muted.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Ad',
                            style: context.textStyles.caption.copyWith(
                              color: colors.onPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        end: 6,
                        bottom: 0,
                        child: AppIcon(
                          AppAssets.iconSwap,
                          size: 74,
                          color: colors.onPrimary.withValues(alpha: 0.28),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.headline.copyWith(
                              color: colors.onPrimary,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.body.copyWith(
                              color: colors.onPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// «قايض حسب الفئة»: two horizontally scrolling rows of image
/// tiles with arched tops, each opening the category's real ads.
class _CategoryTiles extends StatelessWidget {
  const _CategoryTiles({required this.cubit});

  final SwapCubit cubit;

  @override
  Widget build(BuildContext context) {
    final categories = cubit.category;
    final columns = (categories.length + 1) ~/ 2;
    return SizedBox(
      height: 248,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: columns,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, column) {
          return Column(
            children: [
              for (var row = 0; row < 2; row++)
                if (column * 2 + row < categories.length)
                  Padding(
                    padding: EdgeInsets.only(bottom: row == 0 ? 10 : 0),
                    child: _tile(context, categories[column * 2 + row]),
                  )
                else
                  const SizedBox(width: 96, height: 119),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, CategoryMainModel category) {
    final colors = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        cubit.getProductData(category.cId);
        Navigator.pushNamed(
          context,
          ProductView.routeName,
          arguments: ScreenArgs(categoryMainModel: category),
        );
      },
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            Container(
              width: 96,
              height: 82,
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: category.image.isEmpty
                  ? AppIcon(AppAssets.iconCategories, color: colors.accent)
                  : AppNetworkImage(
                      imageUrl: category.image,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              height: 32,
              child: Text(
                category.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.textStyles.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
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
