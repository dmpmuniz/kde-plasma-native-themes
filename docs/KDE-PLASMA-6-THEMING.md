# Native Theme Development Guide — KDE Plasma 6.8

Technical reference for creating and maintaining **100% native** KDE Plasma 6.8 themes in this repository — **no Kvantum** and **no C++ compilation**.

---

## 1. Official KDE References

| Topic | Official Docs / Repository |
| --- | --- |
| Plasma Style overview | https://develop.kde.org/docs/plasma/theme/ |
| SVGs, 9-patch, hints, and `current-color-scheme` | https://develop.kde.org/docs/plasma/theme/theme-details/ |
| Global Theme (Look and Feel / `defaults`) | https://develop.kde.org/docs/plasma/theme/theme-look-and-feel/ |
| Aurorae (window decorations v2) | https://develop.kde.org/docs/plasma/aurorae/ and https://invent.kde.org/plasma/aurorae |
| KDE Union (CSS theme engine) | https://invent.kde.org/plasma/union and https://api.kde.org/union-index.html |
| Official Plasma 6.8 mirror in this repo | [base/](../base/) (`breeze`, `oxygen`, `breeze-desktoptheme`, `breeze-lookandfeel`) |

---

## 2. Five-Layer Architecture in Plasma 6.8

A complete Plasma 6.8 theme combines independent layers installed under `${XDG_DATA_HOME:-$HOME/.local/share}`:

| Layer | Install path | Controls |
| --- | --- | --- |
| **Color Scheme** | `color-schemes/<id>.colors` | Qt/KDE app colors, toolbars, menus, and **context menus (`QMenu`)** |
| **Plasma Style** | `plasma/desktoptheme/<id>/` | Panel, Kickoff, system tray, notifications, tooltips, Task Manager (`tasks.svg`), and QML popups |
| **Window Decoration** | `aurorae/themes/<id>/` | Titlebar, window buttons (close/maximize/minimize), borders, and shadows (KWin Aurorae v2) |
| **Global Theme** | `plasma/look-and-feel/<id>/` | Bundle (`contents/defaults`) selecting app style, colors, Plasma Style, Aurorae, fonts, and icons |
| **Application Style (Breeze / Union)** | `widgetStyle` in `kdeglobals` + `union/styles/<id>/` | Drawing of buttons, menus, tabs, scrollbars, and inputs in QtWidgets and QtQuick/Kirigami |

---

## 3. Critical Boundary: Why Context Menus Mix Light and Dark

Plasma 6.8 runs **two color subsystems** simultaneously:

1. **QtWidgets apps and context menus (`QMenu`):** including right-click menus on the panel, task manager, and desktop. These read the global **Color Scheme** (`[kdeglobals][General] ColorScheme=...`).
2. **Plasma surfaces and popups (`KSvg::FrameSvg` / QML):** panel, Kickoff, calendar, system tray, tooltips. These read **`desktoptheme/<id>/colors`** (if present) or fall back to the global Color Scheme.

**Direct consequence:**
- In **hybrid** themes (e.g., `Breeze Twilight` or classic Xubuntu: **Light** `color-schemes` + **Dark** `desktoptheme/colors`), any `QMenu` opened from the dark panel uses the **Light** scheme, creating a light-menu-on-dark-popup mismatch.
- Keeping `desktoptheme/<id>/colors` at the **same polarity** as `color-schemes/<id>.colors` (both light or both dark) keeps context menus, side menus, and Plasma popups visually consistent.
- If a dark panel is wanted inside an otherwise light theme without darkening QML popups, keep `desktoptheme/<id>/colors` light and style only `panel-background.svg` (or accept the hybrid split like `Breeze Twilight`).

---

## 4. Layer Rules (Verified on Plasma 6.8)

### 4.1 Plasma Style (`desktoptheme/` and `KSvg::FrameSvg`)
1. **Never build `FrameSvg` geometry from scratch:** always derive from [base/breeze-desktoptheme/breeze/](../base/breeze-desktoptheme/breeze/). Plasma 6.8 relies on exact coordinates for:
   - `hint-*-inset` (`~0px`, value `9.9999999e-09` on the exact frame edge);
   - `hint-*-margin` (`4x4` aligned to the 9-patch edges);
   - `shadow-hint-*-margin` / `shadow-hint-*-inset` (directional `2x10` top/bottom and `10x2` left/right rects);
   - `mask-*` (KWin blur/clip silhouette).
2. **Keep `<style id="current-color-scheme">`:** every custom SVG derived from Breeze must keep the `current-color-scheme` CSS block and `.ColorScheme-Background`, `.ColorScheme-Text`, `.ColorScheme-Highlight`, `.ColorScheme-ButtonFocus`, etc.
3. **No `rgba()` in SVGs:** `QtSvg`/`KSvg` does not support `rgba(...)` in SVG 1.1 attributes and renders it as solid black `#000000`. Always use `#rrggbb` + `fill-opacity`/`stroke-opacity`/`stop-opacity`. Enforced by [scripts/check.sh](../scripts/check.sh).
4. **Never serialize Inkscape SVGs with `xml.etree.ElementTree.write()`:** it mangles namespaces into `ns0:` / `<svg:svg>` prefixes. Apply targeted text/attribute edits only.
5. **Floating panel seam (`widgets/panel-background.svg`):**
   - When docked to a screen edge, Plasma hides `left` and `right`. When **floating**, `left`, `right`, `topleft`, `topright`, `bottomleft`, and `bottomright` are all rendered.
   - In Breeze 6.8, `left` (`rect4144` + `path1785`) and `right` (`rect4140` + `path1902`) overlay a `1px` border on top of the `6px` fill. Changing opacity globally without separating fill and border produces visible dark side seams when floating.
   - Keep `opacity:0` on overlapping border paths (`path1337`, `path1671`, `path1785`, `path1902`) when replacing them with a custom frame/sheen.
6. **Task Manager (`widgets/tasks.svg`):**
   - Preserve `normal-hint-*-margin` for icon and label alignment.
   - Breeze 6.8 uses a thin edge indicator + translucent fill; for Xfce/Greybird-style buttons (subtle rectangle with border and raised active fill), adjust `focus-*`, `hover-*`, `normal-*`, and `minimized-*` while keeping hints intact.
7. **`plasmarc` `[ContrastEffect]` trap:**
   - In KWin, `[ContrastEffect]` with `intensity < 1.0` (e.g., `0.45`) heavily darkens what sits behind panels/popups. Official `breeze-dark/plasmarc` omits `[ContrastEffect]` and uses only `[Wallpaper]` and `[AdaptiveTransparency]`.
8. **Clean inheritance:**
   - Any SVG omitted from `desktoptheme/<id>/` is inherited from Breeze 6.8 and recolored using `desktoptheme/<id>/colors`. Only ship SVGs that are actually modified.
9. **Clear Plasma cache on reinstall:**
   - Reinstalling under the same `Id` without clearing cache causes `plasmashell` to serve stale SVGs:
     ```bash
     rm -rf ~/.cache/plasma_theme_<id>* ~/.cache/plasma-svgelements-*
     systemctl --user restart plasma-plasmashell
     ```

### 4.2 Aurorae v2 (`org.kde.kwin.aurorae.v2`)
- **Required files:** `metadata.desktop` (not `metadata.json`), `<name>rc`, `decoration.svg` (45 elements: 9 parts x 5 prefixes), and button SVGs (`close.svg`, `maximize.svg`, `restore.svg`, `minimize.svg`, each with `active-center`, `hover-center`, `pressed-center`, `inactive-center`).
- **Global Theme (`contents/defaults`):**
  ```ini
  [kwinrc][org.kde.kdecoration2]
  library=org.kde.kwin.aurorae.v2
  theme=__aurorae__svg__<name>
  ```
- **Mandatory 1:1 geometry (`*rc [Layout]` vs `decoration.svg`):**
  - `decoration-top` height == `PaddingTop + TitleEdgeTop + TitleHeight + TitleEdgeBottom`
  - `decoration-maximized-top` height == `TitleEdgeTopMaximized + TitleHeight + TitleEdgeBottomMaximized`
  - `decoration-left` width == `PaddingLeft + BorderLeft`
  - `decoration-right` width == `PaddingRight + BorderRight`
  - `decoration-bottom` height == `PaddingBottom + BorderBottom`
  - Enforced by [scripts/check.sh](../scripts/check.sh).

### 4.3 KDE Union (`Breeze (Union)` — Plasma 6.8 CSS Engine)
Verified directly against official upstream source (`invent.kde.org/plasma/union`):
- **QtWidgets plugin (`src/output/qtwidgets/Union.json`):** registers `"Union"`. Enabled via:
  ```ini
  [kdeglobals][KDE]
  widgetStyle=Union
  ```
- **QtQuick / Kirigami plugin:** enabled via `QT_QUICK_CONTROLS_STYLE=org.kde.union`.
- **Native CSS styles (`src/input/css/CMakeLists.txt`):** installed under `${KDE_INSTALL_DATADIR}/union/styles/<name>/` (or `~/.local/share/union/styles/<name>/`), with `metadata.json` (`"input-type": "css"`, `"input-version": 1`) and CSS files in `contents/css/`.
- **Status in Plasma 6.8 (`src/output/qtwidgets/union.themerc`):** officially labeled experimental / in development.
- **Fallback:** if `widgetStyle=Union` is set without `union` installed, Qt falls back to `Fusion`.
- **Verified host bug (Plasma 6.8):** `Union` hides the wallpaper thumbnail grid in `kcm_wallpaper` (confirmed by isolating with `QT_STYLE_OVERRIDE=Breeze QT_QUICK_CONTROLS_STYLE=org.kde.desktop`). Use `widgetStyle=Breeze` (or `oxygen` / `Windows`) until `Union` matures upstream.

### 4.4 Color Schemes (`.colors`)
- Include all standard Breeze 6.8 sections: `[ColorEffects:Disabled]`, `[ColorEffects:Inactive]`, `[Colors:Button]`, `[Colors:Complementary]`, `[Colors:Header]`, `[Colors:Header][Inactive]`, `[Colors:Selection]`, `[Colors:Tooltip]`, `[Colors:View]`, `[Colors:Window]`, `[General]`, `[KDE]`, `[WM]`.
- Minimum WCAG contrast enforced by [scripts/check.sh](../scripts/check.sh): `>= 7.0:1` for `Window`, `View`, and `Button`; `>= 4.5:1` for `Selection`.

---

## 5. Repository Tooling

- [scripts/sync-upstream.sh](../scripts/sync-upstream.sh): updates `base/` on branch `upstream` from official KDE `Plasma/6.8` repos.
- [scripts/theme.sh](../scripts/theme.sh): lists, scaffolds (`new`), and installs themes under `themes/`.
- [scripts/install-template.sh](../scripts/install-template.sh): canonical installer copied to every `themes/<name>/install.sh` (supports `--prefix` and `--only`).
- [scripts/check.sh](../scripts/check.sh): checks shell syntax, installer parity, metadata, Aurorae v2 (45 elements + 1:1 geometry + buttons), wallpaper KPackages, forbidden `rgba()`, `current-color-scheme`, `contents/colors` sync, 10-field `QFont` weights, WCAG contrast, `AGENTS.md` frontmatter, no local file URLs, and dry installs.

---

## 6. Verified Host Pitfalls (Plasma 6.8)

1. **10-field `QFont` weight scale (`contents/defaults`):** strings like `Noto Sans,9,-1,5,50,0,0,0,0,0` use the legacy Qt 5 scale (`0..99`: `50=Normal`, `75=Bold`). Values like `400` or `700` clamp to `99` and make the entire desktop Extra Bold.
2. **Global Theme `contents/colors` priority:** `KLookAndFeelManager::save()` reads `lookandfeel/<id>/contents/colors` before searching `color-schemes/`. Embedding a byte-for-byte copy of `color-schemes/<id>.colors` ensures reliable switching. Enforced by [scripts/check.sh](../scripts/check.sh) and generated by [scripts/theme.sh](../scripts/theme.sh).
3. **KWin 6 `BorderSize` overrides Aurorae `*rc`:**
   - `NoSides` (Plasma 6 default) collapses body `BorderLeft`/`Right`/`Bottom` to `0px` while the titlebar keeps a `1px` outline.
   - `Tiny` renders a thin `2px` continuous frame.
   - `Normal` renders a thicker `4px` frame.
   - Always set both `BorderSize` and `BorderSizeAuto=false` under `[kwinrc][org.kde.kdecoration2]` in `contents/defaults`. If `plasma-apply-lookandfeel` does not overwrite an existing user setting, apply it explicitly:
     ```bash
     kwriteconfig6 --file kwinrc --group "org.kde.kdecoration2" --key "BorderSize" "Tiny"
     kwriteconfig6 --file kwinrc --group "org.kde.kdecoration2" --key "BorderSizeAuto" "false"
     dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure
     ```
4. **SVG paint order (Aurorae and Plasma):** semi-transparent highlights (e.g., the `1px` top highlight on a titlebar or `greybird-top-sheen` in `panel-background.svg`) must be declared **after** the opaque base rect, otherwise they become transparent slits (Aurorae) or get completely occluded (panel). Corner shadows in `decoration-topleft`/`topright` must span the full titlebar height down to `decoration-left`/`right`.
5. **Wallpaper KPackages (`wallpapers/<Id>/`):** verified against Plasma 6.8 `breeze/wallpapers/Next/metadata.json` — image wallpaper packages must **not** set `"KPackageStructure": "Plasma/Wallpaper"` (that key is for QML wallpaper plugins such as `org.kde.image`). Use `<width>x<height>.png` in `contents/images/` and `contents/images_dark/`. Do not invoke `plasma-apply-wallpaperimage` inside `install.sh`.
