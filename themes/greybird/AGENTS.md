---
title: "Greybird — Native Technical Guide for LLMs (KDE Plasma 6.8)"
theme_id: greybird
variants:
  - light
  - dark
status: refined
target_plasma: "6.8"
widget_style: Breeze
plasma_base: breeze
window_decoration: org.kde.kwin.aurorae.v2
wallpaper_package: GreybirdXfce
hard_constraints:
  - no-kvantum
  - no-cpp-compilation
  - native-plasma-6
  - kiss
upstream_references:
  - https://github.com/shimmerproject/Greybird
  - https://github.com/Xubuntu/xubuntu-artwork
  - https://develop.kde.org/docs/plasma/theme/theme-details/
  - https://develop.kde.org/docs/plasma/aurorae/
  - https://invent.kde.org/plasma/libplasma
  - https://invent.kde.org/plasma/plasma-workspace
license: "GPL-2.0-or-later / LGPL / CC-BY-SA-3.0 (wallpaper)"
---

# Greybird — Technical Documentation for LLMs

Self-contained guide to maintain, adjust, install, and validate **Greybird** (`light` and `dark` variants) on **KDE Plasma 6.8** using native features only (no Kvantum, no C++ compilation).

## 1. Goal & Visual Direction

Reproduce the classic Xubuntu **Greybird** look on Plasma 6.8 with opaque surfaces, high contrast, and zero light/dark mismatch between `QMenu` context menus and Plasma QML popups.

- **Active variants:** `light` (uniform light polarity) and `dark` (soft graphite gray). A former hybrid `twilight` variant was dropped to eliminate light-menu-on-dark-popup mismatches.
- **Application style:** `widgetStyle=Breeze` (do not use `Union` while it remains experimental in Plasma 6.8 — see Section 4.9).
- **Window decoration:** Aurorae v2 (`greybird-light` and `greybird-dark`), `28px` titlebar (`TitleHeight=24`, `TitleEdgeTop/Bottom=2`), subtle rounded top corners (`2x3`), `BorderSize=Tiny` with a continuous `1px` outline around the full window.
- **Fonts:** `Noto Sans 9pt` (matches modern Xubuntu 18.04–24.04 and Plasma 6) and `Noto Sans Bold 9pt` for window titles.
- **Panel:** opaque (`opacity:1`), `1px` top sheen (`greybird-top-sheen`), Xfce-style taskbar buttons, and optional `34px` layout with `Kicker` in `contents/layouts/org.kde.plasma.desktop-layout.js`.
- **Wallpaper:** `GreybirdXfce` package derived from official `xubuntu-xenial.png` (light) and a darkened slate-blue variant (dark).

### Verified Palettes (`color-schemes/*.colors`)

| Section | `light` (`greybird`) bg / fg | `dark` (`greybird-dark`) bg / fg |
| --- | --- | --- |
| `[Colors:Window]` | `206,206,206` (`#cecece`) / `52,52,52` (`#343434`) | `59,62,63` (`#3b3e3f`) / `238,238,236` (`#eeeeec`) |
| `[Colors:View]` | `252,252,252` (`#fcfcfc`) / `33,33,33` (`#212121`) | `47,49,51` (`#2f3133`) / `238,238,236` (`#eeeeec`) |
| `[Colors:Button]` | `216,216,216` (`#d8d8d8`) / `48,48,48` (`#303030`) | `68,71,73` (`#444749`) / `238,238,236` (`#eeeeec`) |
| `[Colors:Header]` | `198,198,198` (`#c6c6c6`) / `52,52,52` (`#343434`) | `52,55,56` (`#343738`) / `238,238,236` (`#eeeeec`) |
| `[Colors:Selection]` | `42,118,198` (`#2a76c6`) / `255,255,255` (`#ffffff`) | `43,116,194` (`#2b74c2`) / `255,255,255` (`#ffffff`) |

*Note:* `dark/desktoptheme/greybird-dark/colors` sets `[Colors:Button] DecorationFocus` to `42,118,198` (darker than the app scheme) to hold `>= 5.5:1` contrast for white text on active taskbar entries (`tasks.svg` at `opacity="0.62"` over `#3b3e3f`).

## 2. Directory Layout

```text
greybird/
├── AGENTS.md                           This guide
├── install.sh                          Standalone installer (supports --prefix and --only)
├── aurorae/                            Shared across variants
│   ├── greybird-light/                 metadata.desktop, greybird-lightrc, decoration.svg, 9 button SVGs
│   └── greybird-dark/                  metadata.desktop, greybird-darkrc, decoration.svg, 9 button SVGs
├── wallpapers/
│   └── GreybirdXfce/                   metadata.json (no KPackageStructure) + contents/images{,_dark}/2560x1600.png
├── light/
│   ├── color-schemes/greybird.colors
│   ├── desktoptheme/greybird/          colors, metadata.json, plasmarc, 9 Breeze 6.8-derived SVGs
│   └── lookandfeel/local.greybird/     metadata.json, contents/{colors,defaults,layouts/}
└── dark/
    ├── color-schemes/greybird-dark.colors
    ├── desktoptheme/greybird-dark/     colors, metadata.json, plasmarc, 9 Breeze 6.8-derived SVGs
    └── lookandfeel/local.greybird-dark/ metadata.json, contents/{colors,defaults,layouts/}
```

**Install mapping (`install.sh` -> `${XDG_DATA_HOME:-$HOME/.local/share}`):**
- `color-schemes/*.colors` -> `color-schemes/`
- `desktoptheme/<id>/` -> `plasma/desktoptheme/<id>/`
- `lookandfeel/<id>/` -> `plasma/look-and-feel/<id>/`
- `aurorae/<id>/` -> `aurorae/themes/<id>/` (installed even with `--only`)
- `wallpapers/<id>/` -> `wallpapers/<id>/` (installed even with `--only`)

## 3. Install, Apply & Reload (KDE Plasma 6.8)

```bash
# Install both variants (or pass --only light | --only dark)
./install.sh

# Dry install without touching the active session
./install.sh --prefix /tmp/greybird-test

# Required cache clear when reinstalling under the same Id
rm -rf ~/.cache/plasma_theme_greybird* ~/.cache/plasma-svgelements-*

# Apply Global Theme (local.greybird for light, local.greybird-dark for dark)
plasma-apply-lookandfeel -a local.greybird-dark

# Ensure widgetStyle=Breeze and BorderSize=Tiny if Global Theme skips existing keys
kwriteconfig6 --file kdeglobals --group "KDE" --key "widgetStyle" "Breeze"
kwriteconfig6 --file kwinrc --group "org.kde.kdecoration2" --key "BorderSize" "Tiny"
kwriteconfig6 --file kwinrc --group "org.kde.kdecoration2" --key "BorderSizeAuto" "false"

# Reload Plasma and KWin
systemctl --user restart plasma-plasmashell
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure

# Apply wallpaper (optional; install.sh does not alter the active session)
plasma-apply-wallpaperimage "${XDG_DATA_HOME:-$HOME/.local/share}/wallpapers/GreybirdXfce"
```

*Optional panel layout (`34px` + `Kicker` + `Task Manager`):* applied only when **Desktop layout** is checked in System Settings or `--resetLayout` is passed to `plasma-apply-lookandfeel` (replaces existing panels).

## 4. Consolidated Technical Rules (Plasma 6.8 + Qt 6)

Rules verified against official Plasma 6.8 source and real-session testing:

1. **Five-layer architecture & clean inheritance:** keep only modified SVGs in `desktoptheme/<id>/` (9 here). Missing SVGs inherit from Breeze 6.8 and are recolored via `desktoptheme/<id>/colors`. Never rewrite Inkscape SVGs with `xml.etree.ElementTree.write()` (corrupts namespaces with `ns0:`/`<svg:svg>`).
2. **`QtSvg` / `KSvg::FrameSvg` constraints:** never use `rgba(...)` in SVG attributes (`QtSvg` renders it as `#000000`). Use `#rrggbb` + `fill-opacity`/`stroke-opacity`/`stop-opacity`. Derive geometry from Breeze 6.8, preserving `<style id="current-color-scheme">`, `.ColorScheme-*`, `hint-*-inset` (`9.9999999e-09`), `hint-*-margin`, `shadow-hint-*`, and `mask-*`. Keep `opacity:1` / `opacity="1"` on opaque surfaces (`panel-background.svg`, `dialogs/background.svg`, `widgets/tooltip.svg`, `translucent/*`, `widgets/plasmoidheading.svg`).
3. **SVG paint order & floating panel seam:** declare semi-transparent highlights **after** opaque base rects: `greybird-top-sheen` after `rect4152` in `panel-background.svg`; `grad-act`/`grad-inact` before the `1px` top highlight at `y=11` (normal) and `y=0` (maximized) in Aurorae `decoration.svg`. Keep `opacity:0` on `path1337`, `path1671`, `path1785`, and `path1902` in `panel-background.svg`, `dialogs/background.svg`, and `tooltip.svg` to avoid floating-panel side seams.
4. **`QMenu` vs Plasma QML & `ContrastEffect`:** QtWidgets apps and context menus (`QMenu`, including panel right-click) read `color-schemes/*.colors`. QML popups read `desktoptheme/<id>/colors`. Keep matching polarities. Omit `[ContrastEffect]` in `plasmarc` so KWin does not darken panels/popups.
5. **10-field `QFont` weight scale in Qt 6:** in `contents/defaults`, 10-field font strings (`Noto Sans,9,-1,5,50,0,0,0,0,0`) use the legacy Qt 5 scale (`0..99`: `50=Normal`, `75=Bold`). Values `400`/`700` clamp to `99` (Extra Bold).
6. **`contents/colors` priority in `KLookAndFeelManager`:** `KLookAndFeelManager::save()` reads `lookandfeel/<id>/contents/colors` before searching `color-schemes/`. Keep a byte-for-byte copy of `color-schemes/<id>.colors` inside each `lookandfeel` package.
7. **Aurorae v2 (`org.kde.kwin.aurorae.v2`):** requires `metadata.desktop` (not `.json`), `<name>rc`, `decoration.svg` (45 elements: 9 parts x 5 prefixes), and button SVGs (`close`, `maximize`, `restore`, `minimize`, each with 4 states). Match `*rc [Layout]` and `decoration.svg` dimensions 1:1. Corner shadows (`sh-tl-*`, `sh-bl-*`) use corner-aligned elliptical radial gradients (`translate(14,10) scale(14,10)` and `translate(14,2) scale(14,18)`). Global KWin `BorderSize` overrides `*rc` (`NoSides` = `0px`, `Tiny` = `2px`, `Normal` = `4px`); always set `BorderSizeAuto=false`.
8. **Wallpaper packages (`wallpapers/<Id>/`):** never set `"KPackageStructure": "Plasma/Wallpaper"` on image wallpaper `metadata.json` (that key is for QML wallpaper plugins). Follow `Next/metadata.json` schema (`KPlugin.Id` equals folder name). Prefer `<width>x<height>.png` in `contents/images/` and `contents/images_dark/`. Do not call `plasma-apply-wallpaperimage` inside `install.sh`.
9. **`widgetStyle=Union` status in Plasma 6.8:** experimental `Union` hides the wallpaper thumbnail grid in `kcm_wallpaper`. Keep `widgetStyle=Breeze` until fixed upstream.
10. **Automated checks:** minimum WCAG contrast `>= 7.0:1` (`Window`, `View`, `Button`) and `>= 4.5:1` (`Selection`). Render `decoration.svg` headlessly over `#ff00ff` after edits (zero slits and continuous shadows at `x=13` and `x=58`). In this monorepo, run `../../scripts/check.sh` before committing.

## 5. Privacy

This file contains no personal names, usernames, hostnames, personal emails, or local home paths.
