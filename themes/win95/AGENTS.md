---
title: "Windows 95 Classic — Native Technical Guide for LLMs (KDE Plasma 6.8)"
theme_id: win95
variants:
  - win95
status: draft
target_plasma: "6.8"
widget_style: Windows
plasma_base: breeze-light
window_decoration: org.kde.breeze
wallpaper_package: Next
hard_constraints:
  - no-kvantum
  - no-cpp-compilation
  - native-plasma-6
  - kiss
upstream_references:
  - https://github.com/grassmunk/Chicago95
  - https://develop.kde.org/docs/plasma/theme/theme-details/
  - https://develop.kde.org/docs/plasma/aurorae/
license: "GPL-2.0-or-later"
---

# Windows 95 Classic — Technical Documentation for LLMs

Self-contained guide to maintain, refine, install, and validate **Windows 95 Classic** on **KDE Plasma 6.8** using native features only (no Kvantum, no C++ compilation).

## 1. Goal & Visual Direction

Recreate the **Windows 95 Classic** aesthetic (`#c0c0c0` gray, `#000080` navy headers/selection, 3D beveled edges, zero transparency) using Qt 6's built-in **`Windows`** widget style and Plasma 6.8's **`breeze-light`** shell.

- **Status:** `draft` (complete palette, `widgetStyle=Windows`, 0 custom SVGs — inherits 100% from Breeze 6.8 recolored by `desktoptheme/win95/colors`, `AdaptiveTransparency=false`, `ContrastEffect=false`).
- **Visual reference:** `grassmunk/Chicago95` (Xfce/GTK reference for palette and proportions only; no Kvantum or GTK assets imported).
- **Pending refinement work:**
  - Copy `color-schemes/win95.colors` to `lookandfeel/local.win95/contents/colors` (see Section 4.6).
  - Create a beveled **Aurorae v2** decoration matching Windows 95 (sharp corners, `#000080` active / `#808080` inactive titlebar, square 3D `_ □ ×` buttons) to replace `org.kde.breeze`.
  - Add minimal Breeze 6.8-derived SVGs (`panel-background.svg`, `dialogs/background.svg`, `widgets/tasks.svg`) with `0px` corners, `opacity:1`, and 3D Win95 bevels.
  - Consider a classic solid teal (`#008080`) wallpaper package.

### Current Palette (`color-schemes/win95.colors`)

| Section | `BackgroundNormal` | `ForegroundNormal` |
| --- | --- | --- |
| `[Colors:Window]` | `192,192,192` (`#c0c0c0`) | `0,0,0` (`#000000`) |
| `[Colors:View]` | `255,255,255` (`#ffffff`) | `0,0,0` (`#000000`) |
| `[Colors:Button]` | `192,192,192` (`#c0c0c0`) | `0,0,0` (`#000000`) |
| `[Colors:Header]` | `0,0,128` (`#000080`) | `255,255,255` (`#ffffff`) |
| `[Colors:Selection]` | `0,0,128` (`#000080`) | `255,255,255` (`#ffffff`) |

## 2. Directory Layout

```text
win95/
├── AGENTS.md                           This guide
├── install.sh                          Standalone installer (supports --prefix)
├── color-schemes/
│   └── win95.colors
├── desktoptheme/
│   └── win95/                          colors, metadata.json, plasmarc (0 SVGs; inherits Breeze 6.8)
└── lookandfeel/
    └── local.win95/                    metadata.json, contents/defaults
```

**Install mapping (`install.sh` -> `${XDG_DATA_HOME:-$HOME/.local/share}`):**
- `color-schemes/*.colors` -> `color-schemes/`
- `desktoptheme/win95/` -> `plasma/desktoptheme/win95/`
- `lookandfeel/local.win95/` -> `plasma/look-and-feel/local.win95/`

## 3. Install, Apply & Reload (KDE Plasma 6.8)

```bash
./install.sh
# Dry install:
./install.sh --prefix /tmp/win95-test

# Required cache clear when reinstalling under the same Id
rm -rf ~/.cache/plasma_theme_win95* ~/.cache/plasma-svgelements-*

# Apply Global Theme
plasma-apply-lookandfeel -a local.win95
# Explicit color and widgetStyle fallback until contents/colors exists:
plasma-apply-colorscheme win95
kwriteconfig6 --file kdeglobals --group "KDE" --key "widgetStyle" "Windows"

# Reload shell
systemctl --user restart plasma-plasmashell
```

## 4. Consolidated Technical Rules (Plasma 6.8 + Qt 6)

1. **Five-layer architecture & clean inheritance:** keep only SVGs that genuinely differ from Breeze 6.8. Never rewrite Inkscape SVGs with `xml.etree.ElementTree.write()` (corrupts namespaces with `ns0:`/`<svg:svg>`).
2. **`QtSvg` / `KSvg::FrameSvg` constraints:** never use `rgba(...)` in SVG attributes (`QtSvg` renders it as `#000000`). Use `#rrggbb` + `fill-opacity`/`stroke-opacity`/`stop-opacity`. Derive Win95 SVGs from Breeze 6.8, preserving `<style id="current-color-scheme">`, `hint-*-inset` (`9.9999999e-09`), `hint-*-margin`, `shadow-hint-*`, and `mask-*`. Keep `opacity:1` and `enabled=false` for `[AdaptiveTransparency]` and `[ContrastEffect]` in `plasmarc`.
3. **SVG paint order & floating panel seam:** declare `1px` bevel highlights **after** opaque base rects so they are not occluded or turned into transparent slits. Overlapping border paths (`path1337/1671/1785/1902`) cause seams if any partial opacity is introduced.
4. **`QMenu` vs Plasma QML:** `QMenu` reads `color-schemes/*.colors`; QML popups read `desktoptheme/<id>/colors`. Keep both light so menus never clash.
5. **10-field `QFont` weight scale in Qt 6:** in `contents/defaults`, 10-field font strings use legacy Qt 5 scale (`0..99`: `50=Normal`, `75=Bold`). Never use `400`/`700` (clamp to `99` = Extra Bold).
6. **`contents/colors` priority in `KLookAndFeelManager`:** `KLookAndFeelManager::save()` reads `lookandfeel/<id>/contents/colors` before searching `color-schemes/`. During refinement, embed a byte-for-byte copy of `color-schemes/win95.colors` at `lookandfeel/local.win95/contents/colors`.
7. **Aurorae v2 (for beveled Win95 borders):** requires `metadata.desktop` (not `.json`), `<name>rc`, `decoration.svg` (45 elements: 9 parts x 5 prefixes), and 4 button SVGs with 1:1 `*rc`-to-SVG geometry. KWin global `BorderSize` overrides `*rc` (`NoSides` = `0px`, `Tiny` = `2px`, `Normal` = `4px` — useful for chunky Win95 bevels); always set `BorderSizeAuto=false`.
8. **Wallpaper packages (`wallpapers/<Id>/`):** if adding a wallpaper, never set `"KPackageStructure": "Plasma/Wallpaper"` in `metadata.json` (reserved for QML plugins). Use `.png` in `contents/images/`. Never auto-apply wallpaper inside `install.sh`.
9. **`widgetStyle=Union` status in Plasma 6.8:** experimental `Union` hides the wallpaper thumbnail grid in `kcm_wallpaper`. Keep Qt 6 native `widgetStyle=Windows`.
10. **Automated checks:** minimum WCAG contrast `>= 7.0:1` (`Window`, `View`, `Button`) and `>= 4.5:1` (`Selection`). If adding Aurorae v2, render `decoration.svg` headlessly over `#ff00ff`. In this monorepo, run `../../scripts/check.sh` before committing.

## 5. Privacy

This file contains no personal names, usernames, hostnames, personal emails, or local home paths.
