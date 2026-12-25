---
title: "Windows 7 Aero — Native Technical Guide for LLMs (KDE Plasma 6.8)"
theme_id: win7-aero
variants:
  - win7-aero
status: draft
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

# Windows 7 Aero — Technical Documentation for LLMs

Self-contained guide to maintain, refine, install, and validate **Windows 7 Aero** on **KDE Plasma 6.8** using native features only (no Kvantum, no C++ compilation).

## 1. Goal & Visual Direction

Approximate the **Windows 7 Aero** aesthetic (light blue glass, `#b9d1ea` titlebar, crisp light buttons, high text contrast) using native **Air** and **Oxygen** on Plasma 6.8 without Kvantum or custom C++ engines.

- **Status:** `draft` (palette applied and 50 `air`-derived SVGs edited; not yet refined against real Plasma 6.8 screenshots).
- **Engine / decoration:** `widgetStyle=oxygen` and `library=org.kde.oxygen` (from `plasma/oxygen`).
- **Pending refinement work:**
  - Copy `color-schemes/win7-aero.colors` to `lookandfeel/local.win7-aero/contents/colors` (see Section 4.6).
  - Review `[ContrastEffect]` in `desktoptheme/win7-aero/plasmarc` (`intensity=0.65`, `contrast=0.45`, `saturation=1.55`) in a live session (see Section 4.4).
  - Consider a dedicated Aurorae v2 decoration (translucent blue Win7 titlebar + Aero buttons) and Aero-styled `widgets/tasks.svg`.
  - Check contrast between light `QMenu` menus and translucent panels/popups; prune unmodified `air` SVGs.

### Current Palette (`color-schemes/win7-aero.colors`)

| Section | `BackgroundNormal` | `ForegroundNormal` |
| --- | --- | --- |
| `[Colors:Window]` | `240,240,240` (`#f0f0f0`) | `24,32,42` (`#18202a`) |
| `[Colors:View]` | `255,255,255` (`#ffffff`) | `24,32,42` (`#18202a`) |
| `[Colors:Button]` | `232,236,242` (`#e8ecf2`) | `24,32,42` (`#18202a`) |
| `[Colors:Header]` | `185,209,234` (`#b9d1ea`) | `24,32,42` (`#18202a`) |
| `[Colors:Selection]` | `30,118,214` (`#1e76d6`) | `255,255,255` (`#ffffff`) |

## 2. Directory Layout

```text
win7-aero/
├── AGENTS.md                           This guide
├── install.sh                          Standalone installer (supports --prefix)
├── color-schemes/
│   └── win7-aero.colors
├── desktoptheme/
│   └── win7-aero/                      colors, metadata.json, plasmarc, 50 SVGs (air base)
└── lookandfeel/
    └── local.win7-aero/                metadata.json, contents/defaults
```

**Install mapping (`install.sh` -> `${XDG_DATA_HOME:-$HOME/.local/share}`):**
- `color-schemes/*.colors` -> `color-schemes/`
- `desktoptheme/win7-aero/` -> `plasma/desktoptheme/win7-aero/`
- `lookandfeel/local.win7-aero/` -> `plasma/look-and-feel/local.win7-aero/`

## 3. Install, Apply & Reload (KDE Plasma 6.8)

```bash
./install.sh
# Dry install:
./install.sh --prefix /tmp/win7-aero-test

# Required cache clear when reinstalling under the same Id
rm -rf ~/.cache/plasma_theme_win7-aero* ~/.cache/plasma-svgelements-*

# Apply Global Theme (requires oxygen installed on host)
plasma-apply-lookandfeel -a local.win7-aero
# Explicit color fallback until contents/colors exists:
plasma-apply-colorscheme win7-aero

# Reload shell
systemctl --user restart plasma-plasmashell
```

## 4. Consolidated Technical Rules (Plasma 6.8 + Qt 6)

1. **Five-layer architecture & clean inheritance:** keep only modified SVGs in `desktoptheme/`. Never rewrite Inkscape SVGs with `xml.etree.ElementTree.write()` (corrupts namespaces with `ns0:`/`<svg:svg>`).
2. **`QtSvg` / `KSvg::FrameSvg` constraints:** never use `rgba(...)` in SVG attributes (`QtSvg` renders it as `#000000`). Use `#rrggbb` + `fill-opacity`/`stroke-opacity`/`stop-opacity`. Preserve `hint-*-inset`, `hint-*-margin`, `shadow-hint-*`, and `mask-*` from upstream `air`.
3. **SVG paint order & floating panel seam:** declare semi-transparent highlights (e.g., Aero glass sheen) **after** base rects. Overlapping `1px` border paths in `panel-background.svg`, `dialogs/background.svg`, and `tooltip.svg` cause double seams when floating or changing opacity.
4. **`QMenu` vs Plasma QML & `ContrastEffect`:** `QMenu` reads `color-schemes/*.colors`; QML popups read `desktoptheme/<id>/colors`. Keep both light. Verify in a live session whether `[ContrastEffect]` `intensity=0.65` preserves the intended bright glass look.
5. **10-field `QFont` weight scale in Qt 6:** in `contents/defaults`, 10-field font strings use legacy Qt 5 scale (`0..99`: `50=Normal`, `75=Bold`). Never use `400`/`700` (clamp to `99` = Extra Bold).
6. **`contents/colors` priority in `KLookAndFeelManager`:** `KLookAndFeelManager::save()` reads `lookandfeel/<id>/contents/colors` before searching `color-schemes/`. During refinement, embed a byte-for-byte copy of `color-schemes/win7-aero.colors` at `lookandfeel/local.win7-aero/contents/colors`.
7. **Aurorae v2 (if replacing `org.kde.oxygen`):** requires `metadata.desktop` (not `.json`), `<name>rc`, `decoration.svg` (45 elements), and 4 button SVGs with 1:1 `*rc`-to-SVG geometry. Use corner-aligned elliptical radial shadows spanning the full titlebar height. KWin global `BorderSize` overrides `*rc` (`NoSides` = `0px`, `Tiny` = `2px`, `Normal` = `4px`); always set `BorderSizeAuto=false`.
8. **Wallpaper packages (`wallpapers/<Id>/`):** if adding a wallpaper, never set `"KPackageStructure": "Plasma/Wallpaper"` in `metadata.json` (reserved for QML plugins). Use `.png` in `contents/images/` (and optionally `contents/images_dark/`). Never auto-apply wallpaper inside `install.sh`.
9. **`widgetStyle=Union` status in Plasma 6.8:** experimental `Union` hides the wallpaper thumbnail grid in `kcm_wallpaper`. Keep `widgetStyle=oxygen` (or `Breeze`) until fixed upstream.
10. **Automated checks:** minimum WCAG contrast `>= 7.0:1` (`Window`, `View`, `Button`) and `>= 4.5:1` (`Selection`). If adding Aurorae v2, render `decoration.svg` headlessly over `#ff00ff`. In this monorepo, run `../../scripts/check.sh` before committing.

## 5. Privacy

This file contains no personal names, usernames, hostnames, personal emails, or local home paths.
