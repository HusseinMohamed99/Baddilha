import 'package:flutter/material.dart';
import 'package:swap_me/core/caching/caching_helper.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_spacing.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/buttons/app_button.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';
import 'package:swap_me/core/widgets/images/app_logo.dart';
import 'package:swap_me/features/onboarding/presentation/views/welcome_view.dart';

/// Onboarding, noon-style in Baddilha's identity: navy brand band
/// (logo + name + slogan + skip), a blue→violet gradient hero card
/// per step, big heavy title, dots, and a 48px next/start button.
/// Four steps, Arabic/English, light/dark, survives 320–402 widths
/// at 1.3 text scale (the middle scrolls instead of overflowing).
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  static const String routeName = 'onboard';

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final _pageController = PageController();
  int _page = 0;

  void _submit() {
    CachingHelper.saveBool('onBoarding', true).then((value) {
      if (value && mounted) {
        Navigator.of(context).pushReplacementNamed(WelcomeView.routeName);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = <({String? icon, String title, String body})>[
      (icon: null, title: l10n.onboarding1Title, body: l10n.onboarding1Body),
      (
        icon: AppAssets.iconCategories,
        title: l10n.onboarding2Title,
        body: l10n.onboarding2Body
      ),
      (
        icon: AppAssets.iconSwap,
        title: l10n.onboarding3Title,
        body: l10n.onboarding3Body
      ),
      (
        icon: AppAssets.iconGift,
        title: l10n.onboarding4Title,
        body: l10n.onboarding4Body
      ),
    ];
    final isLast = _page == pages.length - 1;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: context.colors.navy,
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 14,
              16,
              16,
            ),
            child: Row(
              children: [
                const AppLogo(size: 44, radius: 12),
                Gaps.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appTitle,
                        style: context.textStyles.title.copyWith(
                          color: context.colors.onPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        l10n.brandSlogan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.caption
                            .copyWith(color: context.colors.secondary),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  TextButton(
                    key: const Key('onboarding_skip'),
                    onPressed: _submit,
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.onPrimary,
                      minimumSize: const Size(44, 44),
                    ),
                    child: Text(l10n.skip),
                  ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              physics: const BouncingScrollPhysics(),
              controller: _pageController,
              onPageChanged: (index) => setState(() => _page = index),
              itemCount: pages.length,
              itemBuilder: (context, index) {
                final page = pages[index];
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 260,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [
                              context.colors.primary,
                              context.colors.accent,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            PositionedDirectional(
                              top: -36,
                              end: -24,
                              child: _Halo(size: 140),
                            ),
                            PositionedDirectional(
                              bottom: -48,
                              start: -20,
                              child: _Halo(size: 160),
                            ),
                            if (page.icon == null)
                              const AppLogo(size: 168, radius: 32)
                            else
                              Container(
                                width: 168,
                                height: 168,
                                decoration: BoxDecoration(
                                  color: context.colors.onPrimary
                                      .withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: AppIcon(
                                  page.icon!,
                                  size: 96,
                                  color: context.colors.onPrimary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        page.title,
                        textAlign: TextAlign.center,
                        style: context.textStyles.display.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          height: 1.25,
                        ),
                      ),
                      Gaps.h12,
                      Text(
                        page.body,
                        textAlign: TextAlign.center,
                        style: context.textStyles.body.copyWith(
                          color: context.colors.muted,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 26 : 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? context.colors.accent
                              : context.colors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
                Gaps.h20,
                if (isLast)
                  AppButton.accent(
                    key: const Key('onboarding_start'),
                    label: l10n.start,
                    iconPath: AppAssets.iconSwap,
                    onPressed: _submit,
                  )
                else
                  AppButton.primary(
                    key: const Key('onboarding_next'),
                    label: l10n.next,
                    onPressed: () => _pageController.nextPage(
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOut,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.colors.onPrimary.withValues(alpha: 0.10),
        shape: BoxShape.circle,
      ),
    );
  }
}
