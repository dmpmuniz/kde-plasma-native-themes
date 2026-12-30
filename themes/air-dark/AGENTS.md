---
title: "Air Dark — Native Technical Guide for LLMs (KDE Plasma 6.8)"
theme_id: air-dark
variants:
  - air-dark
status: refined
target_plasma: "6.8"
widget_style: oxygen
plasma_base: air
window_decoration: org.kde.oxygen
wallpaper_package: Elarun
hard_constraints:
  - no-kvantum
  - no-cpp-compilation
  - native-plasma-6
  - kiss
upstream_references:
  - https://invent.kde.org/plasma/oxygen
  - https://develop.kde.org/docs/plasma/theme/theme-details/
  - https://develop.kde.org/docs/plasma/theme/theme-look-and-feel/
license: "GPL-2.0-or-later"
---

# Air Dark — Technical Documentation for LLMs

Self-contained guide to maintain, refine, install, and validate **Air Dark** on **KDE Plasma 6.8** using native features only (no Kvantum, no C++ compilation).

## 1. Goal & Visual Direction

Dark frosted-glass variant of KDE's official **Air** (Oxygen) theme in neutral charcoal/graphite, preserving Air's achromatic translucent identity and ice-blue interaction accents without resembling traditional Oxygen Dark.

- **Status:** `refined` (palette, WCAG contrast across all foreground roles, frosted-glass surfaces, widget states, and Plasma 6.8 elements refined across 47 `air`-derived SVGs; pending final live Plasma 6.8 screenshot tuning).
- **Engine / decoration:** `widgetStyle=oxygen` and `library=org.kde.oxygen` (from `plasma/oxygen`).
- **Completed refinements:**
  - Embedded byte-for-byte `color-schemes/air-dark.colors` at `lookandfeel/local.air-dark/contents/colors` and synchronized `desktoptheme/air-dark/colors` (including `[ColorEffects:*]` and `[Colors:Header][Inactive]`).
  - Lifted all foreground roles across every color group to WCAG AA `>= 4.5:1` (Selection `35,92,158` -> `6.42:1` normal, `>= 4.79:1` across secondary roles).
  - Removed `[ContrastEffect]` from `desktoptheme/air-dark/plasmarc` (matching `breeze-dark` to avoid KWin `intensity < 1.0` over-darkening) and aligned `contents/defaults` wallpaper to `Elarun`.
  - Calibrated frosted-glass opacities across `translucent/`, `solid/`, `opaque/`, and fallback surfaces (fixing `thick-center` and `balloon-tip-*` opacity leaks) and raised `plasmoidheading.svg` / `line.svg` contrast.
  - Refined `tasks.svg` (`focus`, `hover`, `attention` states), converted `media-delegate.svg` to dark slate, converted `slider.svg` cyan glow to `ColorScheme-Highlight`, aligned `lineedit.svg` focus glow, removed duplicate `<style>` in `tabbar.svg`, eliminated 49 `white@0` gradient fringing stops across 21 SVGs, and updated all 14 `current-color-scheme` CSS fallbacks.
  - Added Plasma 6.8 widget states (`button.svg` `toolbutton-*`, `lineedit.svg` `focusframe-*`, `listitem.svg` `hover-*`), dropped 3 dead KDE 4/Plasma 5 legacy SVGs (`branding.svg`, `translucent/dialogs/krunner.svg`, `translucent/widgets/extender-background.svg`), and stripped upstream `/home/` Inkscape metadata.
- **Pending live-session verification:**
  - Verify panel/popup/tooltip glass opacity (`0.42`/`0.36`/`0.38`, lighter slate `#242d3a` + `ContrastEffect` `contrast=0.5`/`intensity=1.0`/`saturation=1.4`), `plasmoidheading.svg` (`0.26`), menus, borders (`0.10`), and Task Manager readability on real Plasma 6.8 screenshots with KWin blur enabled.

### Current Palette (`color-schemes/air-dark.colors`)

| Section | `BackgroundNormal` | `ForegroundNormal` |
| --- | --- | --- |
| `[Colors:Window]` | `40,40,40` (`#282828`) | `240,240,240` (`#f0f0f0`) |
| `[Colors:View]` | `28,28,28` (`#1c1c1c`) | `240,240,240` (`#f0f0f0`) |
| `[Colors:Button]` | `53,53,53` (`#353535`) | `240,240,240` (`#f0f0f0`) |
| `[Colors:Header]` | `45,45,45` (`#2d2d2d`) | `240,240,240` (`#f0f0f0`) |
| `[Colors:Selection]` | `42,100,166` (`#2a64a6`) | `255,255,255` (`#ffffff`) |

## 2. Directory Layout

```text
air-dark/
├── AGENTS.md                           This guide
├── install.sh                          Standalone installer (supports --prefix)
├── color-schemes/
│   └── air-dark.colors
├── desktoptheme/
│   └── air-dark/                       colors, metadata.json, plasmarc, 47 SVGs (air base + Plasma 6.8 states)
└── lookandfeel/
    └── local.air-dark/                 metadata.json, contents/defaults, contents/colors, contents/previews/preview.png
```

**Install mapping (`install.sh` -> `${XDG_DATA_HOME:-$HOME/.local/share}`):**
- `color-schemes/*.colors` -> `color-schemes/`
- `desktoptheme/air-dark/` -> `plasma/desktoptheme/air-dark/`
- `lookandfeel/local.air-dark/` -> `plasma/look-and-feel/local.air-dark/`

## 3. Install, Apply & Reload (KDE Plasma 6.8)

```bash
./install.sh
# Dry install:
./install.sh --prefix /tmp/air-dark-test

# Required cache clear when reinstalling under the same Id
rm -rf ~/.cache/plasma_theme_air-dark* ~/.cache/plasma-svgelements-*

# Apply Global Theme (requires oxygen installed on host)
plasma-apply-lookandfeel -a local.air-dark
# Explicit color fallback until contents/colors exists:
plasma-apply-colorscheme air-dark

# Reload shell
systemctl --user restart plasma-plasmashell
```

## 4. Consolidated Technical Rules (Plasma 6.8 + Qt 6)

1. **Five-layer architecture & clean inheritance:** keep only modified SVGs in `desktoptheme/`. Never rewrite Inkscape SVGs with `xml.etree.ElementTree.write()` (corrupts namespaces with `ns0:`/`<svg:svg>`).
2. **`QtSvg` / `KSvg::FrameSvg` constraints:** never use `rgba(...)` in SVG attributes (`QtSvg` renders it as `#000000`). Use `#rrggbb` + `fill-opacity`/`stroke-opacity`/`stop-opacity`. Preserve `hint-*-inset`, `hint-*-margin`, `shadow-hint-*`, and `mask-*` from upstream `air`.
3. **SVG paint order & floating panel seam:** declare semi-transparent highlights **after** opaque base rects. Overlapping `1px` border paths in `panel-background.svg`, `dialogs/background.svg`, and `tooltip.svg` cause double seams when floating or changing opacity.
4. **`QMenu` vs Plasma QML & `ContrastEffect`:** `QMenu` reads `color-schemes/*.colors`; QML popups read `desktoptheme/<id>/colors`. Keep both dark. Check whether `[ContrastEffect]` `intensity=0.55` darkens surfaces too heavily in a live session.
5. **10-field `QFont` weight scale in Qt 6:** in `contents/defaults`, 10-field font strings use legacy Qt 5 scale (`0..99`: `50=Normal`, `75=Bold`). Never use `400`/`700` (clamp to `99` = Extra Bold).
6. **`contents/colors` priority in `KLookAndFeelManager`:** `KLookAndFeelManager::save()` reads `lookandfeel/<id>/contents/colors` before searching `color-schemes/`. During refinement, embed a byte-for-byte copy of `color-schemes/air-dark.colors` at `lookandfeel/local.air-dark/contents/colors`.
7. **Aurorae v2 (if replacing `org.kde.oxygen`):** requires `metadata.desktop` (not `.json`), `<name>rc`, `decoration.svg` (45 elements), and 4 button SVGs with 1:1 `*rc`-to-SVG geometry. KWin global `BorderSize` overrides `*rc` (`NoSides` = `0px`, `Tiny` = `2px`, `Normal` = `4px`); always set `BorderSizeAuto=false`.
8. **Wallpaper packages (`wallpapers/<Id>/`):** if adding a wallpaper, never set `"KPackageStructure": "Plasma/Wallpaper"` in `metadata.json` (reserved for QML plugins). Use `.png` in `contents/images/` and `contents/images_dark/`. Never auto-apply wallpaper inside `install.sh`.
9. **`widgetStyle=Union` status in Plasma 6.8:** experimental `Union` hides the wallpaper thumbnail grid in `kcm_wallpaper`. Keep `widgetStyle=oxygen` (or `Breeze`) until fixed upstream.
10. **Automated checks:** minimum WCAG contrast `>= 7.0:1` (`Window`, `View`, `Button`) and `>= 4.5:1` (`Selection`). In this monorepo, run `../../scripts/check.sh` before committing.

## 5. Privacy

This file contains no personal names, usernames, hostnames, personal emails, or local home paths.
