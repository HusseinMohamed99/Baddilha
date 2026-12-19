# بدّلها | Baddilha — Design System

The single source of truth for how Baddilha looks. Any screen, preview,
landing, or store asset must follow this file exactly — not approximate it.

## Identity
- Name: **بدّلها** (Arabic) / **Baddilha** (English). Slogan: «قايض حاجتك بحاجة تانية».
- Logo: 3D clay hands exchanging a blue phone and a violet gift on dark navy
  (`assets/branding/baddilha_logo.webp`). **3D is for the logo only** — app
  icon, splash, onboarding-as-logo, favicon, page hero, share card.
- In-app icons: 37 custom flat SVGs (`assets/icons/`), thick rounded strokes,
  organic asymmetric shapes, small violet "swap dot" signature (sky-blue in
  dark, white inside colored buttons). Never library/standard icons.

## Palette
| Token | Value | Use |
|---|---|---|
| Navy night | `#0E0F4F` | brand surface, headers |
| Hands blue | `#5B8DEF` | dark-mode primary, accents |
| Electric blue | `#2F6BFF` | primary actions |
| Violet | `#7B4CF0` | swap/action accent, swap dot |
| Light lavender | `#EEF2FF` | light background |
| Navy ink | `#141736` | light-mode text |
| Deep night | `#070A24` | dark background |

## Typography
- Cairo, heavy headings (800–900), regular body. Arabic and English both.
- Text scale is clamped 0.85–1.3 in-app so large system fonts never break
  layout; every screen must survive 320/360/390/402 widths at 1.3 scale.

## Components
- Buttons: primary/accent/destructive 48px, secondary/outlined 44px,
  text 40px, small 36px; radius 14. Never oversized.
- Cards: radius 16, padding 16. Chips: 32px, radius 999.
- Icons: 24 (bottom-nav 22), identity SVGs only.
- Type: display 28/900, title 20/800, body 15/600, caption 12/700.
- Spacing: 4pt grid (4/8/12/16/20/24); screen padding 16.

## Layout rules
- No fixed pixel widths/heights for cards or overlays; size from the screen.
- Directional positioning only (`PositionedDirectional`, start/end) so RTL
  mirrors correctly; arrows follow reading direction, maps/photos never flip.
- Many tabs/choices = one elegant horizontally scrollable row, never wrapping
  or stacked rows; filter groups collapse into a bottom sheet.
- Standard bottom navigation, duotone identity icons, real photos.
- Share = identity image card + deep link, never plain text alone.
- Loading = shimmer skeletons, never blank screens; images cached.

## Rejected — never re-propose
Teal/yellow/coral palette, two-chasing-arrows logo, flat logo alternatives,
any direction Hussein already rejected.
