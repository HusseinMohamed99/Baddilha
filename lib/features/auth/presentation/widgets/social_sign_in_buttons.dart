import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:swap_me/core/localization/app_localizations_x.dart';
import 'package:swap_me/core/theming/app_colors.dart';
import 'package:swap_me/core/theming/app_spacing.dart';
import 'package:swap_me/core/theming/app_text_styles.dart';
import 'package:swap_me/features/auth/data/social_sign_in_service.dart';

/// Official-style provider buttons in the noon layout: full-width
/// 48px white Google button with the G mark, and the official Apple
/// button — rendered only when Apple is enabled (hidden until an
/// Apple Developer account exists).
class SocialSignInButtons extends StatelessWidget {
  const SocialSignInButtons({
    super.key,
    required this.onGoogle,
    required this.onApple,
    this.busy = false,
  });

  final VoidCallback onGoogle;
  final VoidCallback onApple;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                l10n.orSeparator,
                style: context.textStyles.caption
                    .copyWith(color: context.colors.muted),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        Gaps.h16,
        SizedBox(
          height: 48,
          child: OutlinedButton(
            key: const Key('google_sign_in'),
            onPressed: busy ? null : onGoogle,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1F1F1F),
              side: const BorderSide(color: Color(0xFFDADCE0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'G',
                  style: TextStyle(
                    fontSize: 20,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4285F4),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    l10n.continueWithGoogle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (appleSignInEnabled) ...[
          Gaps.h12,
          SignInWithAppleButton(
            key: const Key('apple_sign_in'),
            text: l10n.continueWithApple,
            height: 48,
            borderRadius: const BorderRadius.all(Radius.circular(14)),
            onPressed: busy ? () {} : onApple,
          ),
        ],
      ],
    );
  }
}
