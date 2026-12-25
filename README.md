# KDE Plasma 6 Native Themes

Monorepo of native KDE Plasma 6.8 themes (no Kvantum, no C++ compilation) alongside a sparse upstream mirror of official KDE `Plasma/6.8` theme sources.

## Notice

I am not a designer and I am not claiming credit for or profiting from anyone else's artwork. These are AI-assisted personal ports and tweaks built for my own KDE Plasma 6.8 setup, kept strictly native without Kvantum or custom C++ engines.

Everything here is shared as-is under `GPL-2.0-or-later` (upstream assets and wallpapers keep their original licenses; see [License & Credits](#license--credits)). There is no commitment to maintain, update, accept requests, or fix bugs. If something breaks or you want changes, clone or fork the repo and make your own.

## Layout

```text
AGENTS.md                Monorepo isolation rules and LLM workflow
LICENSE                  GPL-2.0-or-later
README.md                This file
UPSTREAM.lock            Ref, URLs, and commit SHAs for base/
base/                    Official KDE Plasma/6.8 mirror (branch 'upstream')
  breeze/                plasma/breeze (sparse: colors, kstyle, kdecoration, misc)
  oxygen/                plasma/oxygen (sparse: color-schemes, desktoptheme, lookandfeel, kstyle, kdecoration)
  breeze-desktoptheme/   plasma/libplasma (sparse: breeze, breeze-dark, breeze-light)
  breeze-lookandfeel/    plasma/plasma-workspace (sparse: lookandfeel/)
docs/
  KDE-PLASMA-6-THEMING.md  Shared Plasma 6.8 / Qt 6 technical reference
scripts/
  sync-upstream.sh       Update base/ from official KDE Invent repos
  theme.sh               List, scaffold, and install themes under themes/
  install-template.sh    Canonical installer copied to each themes/*/install.sh
  check.sh               Syntax, installer parity, metadata, SVG, Aurorae, WCAG, frontmatter checks
themes/
  greybird/              Multi-variant (light/, dark/) + aurorae/ + wallpapers/ + install.sh
  dark-air/              Single-variant Air dark theme + install.sh
  win7-aero/             Single-variant Windows 7 Aero approximation + install.sh
  win95/                 Single-variant Windows 95 Classic theme + install.sh
```

Each folder under `themes/` is self-contained and has its own `AGENTS.md` and `install.sh`.

## Themes

| Theme | Status | Native Base | Summary | Installer |
| --- | --- | --- | --- | --- |
| `greybird` | Refined (`light`, `dark`) | `Breeze` + Aurorae v2 | Uniform-polarity Light and graphite Dark palettes, `widgetStyle=Breeze`, `Noto Sans 9pt`, 1:1 Aurorae v2 borders (`BorderSize=Tiny`), 9 Breeze-derived SVGs (opaque panels, no floating side seams, Xfce-style taskbar), `GreybirdXfce` wallpaper package | `./themes/greybird/install.sh [--only light\|dark]` |
| `dark-air` | Draft | `air` (Oxygen) | Cool slate-blue smoked glass palette + 50 edited SVGs; needs `contents/colors` sync and real-session review | `./themes/dark-air/install.sh` |
| `win7-aero` | Draft | `air` (Oxygen) | Light blue Aero-inspired glass palette + 50 edited SVGs; needs `contents/colors` sync and real-session review | `./themes/win7-aero/install.sh` |
| `win95` | Draft | `breeze-light` + `widgetStyle=Windows` | Classic `#c0c0c0` / `#000080` palette using Qt 6 native `Windows` widget style (0 custom SVGs); needs `contents/colors` sync and beveled Aurorae v2 borders | `./themes/win95/install.sh` |

## Install & Apply

Each installer defaults to `${XDG_DATA_HOME:-$HOME/.local/share}` and accepts `--prefix <dir>` for isolated staging.

```bash
./themes/greybird/install.sh              # installs light + dark + shared aurorae & wallpaper
./themes/greybird/install.sh --only dark  # installs dark + shared aurorae & wallpaper
./themes/dark-air/install.sh
./themes/win7-aero/install.sh
./themes/win95/install.sh
```

When reinstalling under the same theme ID, clear Plasma's SVG cache first so `plasmashell` does not serve stale artwork:

```bash
rm -rf ~/.cache/plasma_theme_<id>* ~/.cache/plasma-svgelements-*
plasma-apply-lookandfeel -a local.greybird        # or local.greybird-dark
systemctl --user restart plasma-plasmashell
```

Optional wallpaper application (installers never modify the active wallpaper automatically):

```bash
plasma-apply-wallpaperimage "${XDG_DATA_HOME:-$HOME/.local/share}/wallpapers/GreybirdXfce"
```

## Maintenance & Tooling

```bash
# Sync base/ from official KDE Invent Plasma/6.8 repositories (branch 'upstream')
./scripts/sync-upstream.sh
./scripts/sync-upstream.sh --merge
./scripts/sync-upstream.sh Plasma/6.9

# List official bases and themes under themes/
./scripts/theme.sh list

# Scaffold a new native theme under themes/ (--copy-svgs copies all 120 Breeze SVGs)
./scripts/theme.sh new oxygen-dark my-oxygen "My Oxygen"

# Run all static checks and dry installs
./scripts/check.sh
```

## Documentation

- [AGENTS.md](AGENTS.md) — monorepo isolation rules and workflow constraints for LLMs
- [docs/KDE-PLASMA-6-THEMING.md](docs/KDE-PLASMA-6-THEMING.md) — Plasma 6.8 and Qt 6 theming notes, official KDE references, and verified host pitfalls
- Per-theme LLM guides: [greybird](themes/greybird/AGENTS.md), [dark-air](themes/dark-air/AGENTS.md), [win7-aero](themes/win7-aero/AGENTS.md), [win95](themes/win95/AGENTS.md)

## License & Credits

- Repository scripts, documentation, and theme modifications: [GPL-2.0-or-later](LICENSE).
- Official KDE upstream mirror in `base/`: KDE Breeze, Oxygen, `libplasma`, and `plasma-workspace` (licenses preserved inside `base/*/LICENSES/`).
- `greybird` visual reference: [shimmerproject/Greybird](https://github.com/shimmerproject/Greybird) and [Xubuntu/xubuntu-artwork](https://github.com/Xubuntu/xubuntu-artwork).
- `GreybirdXfce` wallpaper (`themes/greybird/wallpapers/GreybirdXfce/`): derived from `xubuntu-xenial.png` by Pasi Lallinaho (Xubuntu), licensed under `CC-BY-SA-3.0`.
- `win95` visual reference: [grassmunk/Chicago95](https://github.com/grassmunk/Chicago95) (colors/proportions reference only; no GTK or Kvantum assets copied).
