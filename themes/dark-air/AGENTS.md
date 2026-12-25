---
title: "Dark Air — Native Technical Guide for LLMs (KDE Plasma 6.8)"
theme_id: dark-air
variants:
  - dark-air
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

# Dark Air — Technical Documentation for LLMs

Self-contained guide to maintain, refine, install, and validate **Dark Air** on **KDE Plasma 6.8** using native features only (no Kvantum, no C++ compilation).

## 1. Goal & Visual Direction

Dark frosted-glass variant of KDE's official **Air** (Oxygen) theme in cool slate-blue, preserving Air's translucent identity without resembling traditional Oxygen Dark.

- **Status:** `draft` (palette applied and 50 `air`-derived SVGs edited; not yet refined against real Plasma 6.8 screenshots).
- **Engine / decoration:** `widgetStyle=oxygen` and `library=org.kde.oxygen` (from `plasma/oxygen`).
- **Pending refinement work:**
  - Copy `color-schemes/dark-air.colors` to `lookandfeel/local.dark-air/contents/colors` (see Section 4.6).
  - Review `[ContrastEffect]` in `desktoptheme/dark-air/plasmarc` (`intensity=0.55`, `contrast=0.45`, `saturation=1.35`) in a live session to verify panels/popups are not over-darkened (see Section 4.4).
  - Audit and drop SVGs identical to upstream `air`.
  - Verify menus, borders, tooltips, and Task Manager readability on real Plasma 6.8 screenshots.

### Current Palette (`color-schemes/dark-air.colors`)

| Section | `BackgroundNormal` | `ForegroundNormal` |
| --- | --- | --- |
| `[Colors:Window]` | `30,36,45` (`#1e242d`) | `228,236,245` (`#e4ecf5`) |
| `[Colors:View]` | `23,28,36` (`#171c24`) | `228,236,245` (`#e4ecf5`) |
| `[Colors:Button]` | `41,50,64` (`#293240`) | `228,236,245` (`#e4ecf5`) |
| `[Colors:Header]` | `34,41,52` (`#222934`) | `228,236,245` (`#e4ecf5`) |
| `[Colors:Selection]` | `47,111,184` (`#2f6fb8`) | `244,248,253` (`#f4f8fd`) |

## 2. Directory Layout

```text
dark-air/
├── AGENTS.md                           This guide
├── install.sh                          Standalone installer (supports --prefix)
├── color-schemes/
│   └── dark-air.colors
├── desktoptheme/
│   └── dark-air/                       colors, metadata.json, plasmarc, 50 SVGs (air base)
└── lookandfeel/
    └── local.dark-air/                 metadata.json, contents/defaults
```

**Install mapping (`install.sh` -> `${XDG_DATA_HOME:-$HOME/.local/share}`):**
- `color-schemes/*.colors` -> `color-schemes/`
- `desktoptheme/dark-air/` -> `plasma/desktoptheme/dark-air/`
- `lookandfeel/local.dark-air/` -> `plasma/look-and-feel/local.dark-air/`

## 3. Install, Apply & Reload (KDE Plasma 6.8)

```bash
./install.sh
# Dry install:
./install.sh --prefix /tmp/dark-air-test

# Required cache clear when reinstalling under the same Id
rm -rf ~/.cache/plasma_theme_dark-air* ~/.cache/plasma-svgelements-*

# Apply Global Theme (requires oxygen installed on host)
plasma-apply-lookandfeel -a local.dark-air
# Explicit color fallback until contents/colors exists:
plasma-apply-colorscheme dark-air

# Reload shell
systemctl --user restart plasma-plasmashell
```

## 4. Consolidated Technical Rules (Plasma 6.8 + Qt 6)

1. **Five-layer architecture & clean inheritance:** keep only modified SVGs in `desktoptheme/`. Never rewrite Inkscape SVGs with `xml.etree.ElementTree.write()` (corrupts namespaces with `ns0:`/`<svg:svg>`).
2. **`QtSvg` / `KSvg::FrameSvg` constraints:** never use `rgba(...)` in SVG attributes (`QtSvg` renders it as `#000000`). Use `#rrggbb` + `fill-opacity`/`stroke-opacity`/`stop-opacity`. Preserve `hint-*-inset`, `hint-*-margin`, `shadow-hint-*`, and `mask-*` from upstream `air`.
3. **SVG paint order & floating panel seam:** declare semi-transparent highlights **after** opaque base rects. Overlapping `1px` border paths in `panel-background.svg`, `dialogs/background.svg`, and `tooltip.svg` cause double seams when floating or changing opacity.
4. **`QMenu` vs Plasma QML & `ContrastEffect`:** `QMenu` reads `color-schemes/*.colors`; QML popups read `desktoptheme/<id>/colors`. Keep both dark. Check whether `[ContrastEffect]` `intensity=0.55` darkens surfaces too heavily in a live session.
5. **10-field `QFont` weight scale in Qt 6:** in `contents/defaults`, 10-field font strings use legacy Qt 5 scale (`0..99`: `50=Normal`, `75=Bold`). Never use `400`/`700` (clamp to `99` = Extra Bold).
6. **`contents/colors` priority in `KLookAndFeelManager`:** `KLookAndFeelManager::save()` reads `lookandfeel/<id>/contents/colors` before searching `color-schemes/`. During refinement, embed a byte-for-byte copy of `color-schemes/dark-air.colors` at `lookandfeel/local.dark-air/contents/colors`.
7. **Aurorae v2 (if replacing `org.kde.oxygen`):** requires `metadata.desktop` (not `.json`), `<name>rc`, `decoration.svg` (45 elements), and 4 button SVGs with 1:1 `*rc`-to-SVG geometry. KWin global `BorderSize` overrides `*rc` (`NoSides` = `0px`, `Tiny` = `2px`, `Normal` = `4px`); always set `BorderSizeAuto=false`.
8. **Wallpaper packages (`wallpapers/<Id>/`):** if adding a wallpaper, never set `"KPackageStructure": "Plasma/Wallpaper"` in `metadata.json` (reserved for QML plugins). Use `.png` in `contents/images/` and `contents/images_dark/`. Never auto-apply wallpaper inside `install.sh`.
9. **`widgetStyle=Union` status in Plasma 6.8:** experimental `Union` hides the wallpaper thumbnail grid in `kcm_wallpaper`. Keep `widgetStyle=oxygen` (or `Breeze`) until fixed upstream.
10. **Automated checks:** minimum WCAG contrast `>= 7.0:1` (`Window`, `View`, `Button`) and `>= 4.5:1` (`Selection`). In this monorepo, run `../../scripts/check.sh` before committing.

## 5. Privacy

This file contains no personal names, usernames, hostnames, personal emails, or local home paths.
