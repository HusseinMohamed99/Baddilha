import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:swap_me/core/deep_link/ad_link.dart';
import 'package:swap_me/core/helpers/constants/app_assets.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/routing/app_paths.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/core/widgets/icons/app_icon.dart';
import 'package:swap_me/features/ads/presentation/views/ad_by_id_view.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_cubit.dart';
import 'package:swap_me/features/shell/presentation/controller/swap_state.dart';

/// App shell with the noon-style five-item bottom navigation:
/// home, categories, swaps, my account, my requests — the last
/// with a real badge for pending incoming requests plus unread
/// chats. Each tab carries its own navy header band.
class LayoutView extends StatefulWidget {
  const LayoutView({super.key});
  static const String routeName = AppPaths.layout;

  @override
  State<LayoutView> createState() => _LayoutViewState();
}

class _LayoutViewState extends State<LayoutView> {
  @override
  void initState() {
    super.initState();
    // Phase E: a cold-start deep link parked its ad id; open it
    // now that the signed-in shell is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final adId = DeepLinkInbox.consume();
      if (adId == null || !mounted) return;
      Navigator.pushNamed(
        context,
        AdByIdView.routeName,
        arguments: adId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SwapCubit, SwapStates>(
      listener: (context, state) {},
      builder: (context, state) {
        final cubit = SwapCubit.get(context);
        final l10n = context.l10n;
        final requestsBadge =
            cubit.pendingIncomingSwapRequestsCount + cubit.unreadChatsCount;
        return Scaffold(
          body: cubit.screens[cubit.currentIndex],
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(
                top: BorderSide(color: context.colors.border),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 64,
                child: Row(
                  children: [
                    _item(context, 0, AppAssets.iconHome, l10n.home),
                    _item(
                      context,
                      1,
                      AppAssets.iconCategories,
                      l10n.navCategories,
                    ),
                    _item(context, 2, AppAssets.iconSwap, l10n.navSwaps),
                    _item(context, 3, AppAssets.iconUser, l10n.profile),
                    _item(
                      context,
                      4,
                      AppAssets.iconMail,
                      l10n.myRequests,
                      badge: requestsBadge,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _item(
    BuildContext context,
    int index,
    String icon,
    String label, {
    int badge = 0,
  }) {
    final cubit = SwapCubit.get(context);
    final selected = cubit.currentIndex == index;
    // The swaps tab keeps its violet identity color even when it
    // is not selected, like noon's colored middle tab.
    final color = index == 2
        ? context.colors.accent
        : selected
            ? context.colors.navy
            : context.colors.muted;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor =
        selected && dark && index != 2 ? context.colors.secondary : color;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: badge > 0 ? '$label ($badge)' : label,
        child: InkWell(
          onTap: () => cubit.changeBottomNav(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AppIcon(icon, size: 22, color: effectiveColor),
                  if (badge > 0)
                    PositionedDirectional(
                      top: -6,
                      end: -12,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 17),
                        height: 17,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.error,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          '$badge',
                          style: context.textStyles.caption.copyWith(
                            color: context.colors.onPrimary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: context.textStyles.caption.copyWith(
                    color: effectiveColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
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
