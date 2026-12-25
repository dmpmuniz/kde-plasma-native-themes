---
title: "KDE Plasma 6 Native Themes — Monorepo Guide for LLMs"
scope: monorepo
target_plasma: "6.8"
hard_constraints:
  - no-kvantum
  - no-cpp-compilation
  - native-plasma-6
  - kiss
  - strict-theme-isolation
themes:
  - greybird
  - dark-air
  - win7-aero
  - win95
license: "GPL-2.0-or-later"
---

# AGENTS.md — Monorepo Rules

This monorepo holds independent native KDE Plasma 6.8 themes under `themes/` plus a read-only mirror of official KDE `Plasma/6.8` theme sources under `base/`.

## Strict Theme Isolation

- When tasked with editing `themes/<name>/`, **only** modify files inside `themes/<name>/`.
- Do **not** touch any sibling theme under `themes/<other>/`, `base/`, or `scripts/` unless the task explicitly asks for it.
- Never share or symlink runtime assets across theme directories. Every theme under `themes/` must remain self-contained so it can be extracted into its own repository without broken references.
- If a change to `scripts/install-template.sh` is explicitly requested, copy it verbatim to every `themes/*/install.sh` (enforced by `scripts/check.sh`).

## Mandatory Workflow

1. Read `themes/<name>/AGENTS.md` before modifying that theme.
2. Consult [docs/KDE-PLASMA-6-THEMING.md](docs/KDE-PLASMA-6-THEMING.md) for shared Plasma 6.8 / Qt 6 rules (`FrameSvg`, `QMenu` vs QML color boundaries, `QFont` legacy weights, Aurorae v2 metrics, `contents/colors`, wallpaper packages, and `Union` status).
3. Run `./scripts/check.sh` after any edit. Do not commit unless it prints `All checks passed.`.
4. When changing Aurorae v2 SVGs, render `decoration.svg` headlessly over `#ff00ff` to verify zero transparent slits and continuous corner shadows.

## Hard Constraints

- **100% native KDE Plasma 6.8:** no Kvantum, no C++ compilation, K.I.S.S.
- **No direct edits to `base/` on `main`:** update the upstream mirror only on branch `upstream` via `./scripts/sync-upstream.sh`.
- **Clean inheritance:** omit unmodified Plasma SVGs so Plasma 6.8 inherits directly from Breeze; never serialize Inkscape SVGs with `xml.etree.ElementTree.write()`.

## Privacy & Hygiene

- Never commit screenshots (`Captura_de_tela_*.png`, `Screenshot_*.png`), backups (`*.bak`), cache files, or build outputs.
- Never commit personal data or local identifiers (names, usernames, hostnames, personal emails, `/home/<user>` paths, or local file URLs).
- Keep documentation in direct technical English with relative markdown links.
