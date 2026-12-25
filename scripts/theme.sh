#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
BASE_DIR="$REPO_ROOT/base"
THEMES_DIR="$REPO_ROOT/themes"

BASES=(oxygen-dark oxygen-light air breeze breeze-dark breeze-light)

usage() {
  cat <<'EOF'
Usage:
  theme.sh list
  theme.sh new [--copy-svgs] <base> <slug> [Display Name]
  theme.sh install <theme> [--prefix <dir>] [--only <subvariant>]...
  theme.sh -h|--help

Bases:
  oxygen-dark   Oxygen Dark (30th anniversary)
  oxygen-light  Oxygen Light
  air           Air (Plasma style + Oxygen Cold colors)
  breeze        Breeze Classic (inherits system Breeze SVGs unless --copy-svgs)
  breeze-dark   Breeze Dark (inherits system Breeze SVGs unless --copy-svgs)
  breeze-light  Breeze Light (inherits system Breeze SVGs unless --copy-svgs)

Options:
  --copy-svgs   Copy Breeze SVGs into the variant (default: inherit from system).

Install prefix defaults to ${XDG_DATA_HOME:-$HOME/.local/share}.
EOF
}

validate_slug() {
  local slug="$1"
  if [[ ! "$slug" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; then
    echo "Error: invalid slug '$slug' (use lowercase letters, digits, '-' or '_', starting with letter/digit)." >&2
    exit 1
  fi
}

cmd_list() {
  echo "Official bases ($BASE_DIR):"
  for b in "${BASES[@]}"; do
    echo "  $b"
  done
  echo
  echo "Themes ($THEMES_DIR):"
  local found=0
  for d in "$THEMES_DIR"/*/; do
    [[ -d "$d" ]] || continue
    local name
    name="$(basename "$d")"
    [[ -x "$d/install.sh" ]] || continue
    local subs=()
    if [[ ! -d "$d/color-schemes" && ! -d "$d/desktoptheme" && ! -d "$d/lookandfeel" ]]; then
      for sd in "$d"/*/; do
        [[ -d "$sd" ]] || continue
        local sname
        sname="$(basename "$sd")"
        [[ "$sname" == "aurorae" || "$sname" == "wallpapers" ]] && continue
        if [[ -d "$sd/color-schemes" || -d "$sd/desktoptheme" || -d "$sd/lookandfeel" ]]; then
          subs+=("$sname")
        fi
      done
    fi
    if [[ ${#subs[@]} -gt 0 ]]; then
      echo "  $name (${subs[*]})"
    else
      echo "  $name"
    fi
    found=1
  done
  if [[ "$found" -eq 0 ]]; then
    echo "  (none)"
  fi
}

cmd_new() {
  local copy_svgs=0
  local args=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --copy-svgs)
        copy_svgs=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      -*)
        echo "Error: unknown option '$1'" >&2
        usage >&2
        exit 1
        ;;
      *)
        args+=("$1")
        shift
        ;;
    esac
  done

  if [[ ${#args[@]} -lt 2 || ${#args[@]} -gt 3 ]]; then
    usage >&2
    exit 1
  fi
  local base="${args[0]}"
  local slug="${args[1]}"
  local display_name="${args[2]:-$slug}"

  validate_slug "$slug"

  local colors_src="" dt_src="" dt_overlay="" lnf_src="" is_breeze_base=0
  case "$base" in
    oxygen-dark)
      colors_src="$BASE_DIR/oxygen/color-schemes/OxygenDark.colors"
      dt_src="$BASE_DIR/oxygen/desktoptheme/oxygen"
      lnf_src="$BASE_DIR/oxygen/lookandfeel/org.kde.oxygen"
      ;;
    oxygen-light)
      colors_src="$BASE_DIR/oxygen/color-schemes/Oxygen.colors"
      dt_src="$BASE_DIR/oxygen/desktoptheme/oxygen"
      lnf_src="$BASE_DIR/oxygen/lookandfeel/org.kde.oxygenlight"
      ;;
    air)
      colors_src="$BASE_DIR/oxygen/color-schemes/OxygenCold.colors"
      dt_src="$BASE_DIR/oxygen/desktoptheme/air"
      lnf_src="$BASE_DIR/oxygen/lookandfeel/org.kde.air"
      ;;
    breeze)
      colors_src="$BASE_DIR/breeze/colors/BreezeClassic.colors"
      dt_src="$BASE_DIR/breeze-desktoptheme/breeze"
      lnf_src="$BASE_DIR/breeze-lookandfeel/org.kde.breeze"
      is_breeze_base=1
      ;;
    breeze-dark)
      colors_src="$BASE_DIR/breeze/colors/BreezeDark.colors"
      dt_src="$BASE_DIR/breeze-desktoptheme/breeze"
      dt_overlay="$BASE_DIR/breeze-desktoptheme/breeze-dark"
      lnf_src="$BASE_DIR/breeze-lookandfeel/org.kde.breezedark"
      is_breeze_base=1
      ;;
    breeze-light)
      colors_src="$BASE_DIR/breeze/colors/BreezeLight.colors"
      dt_src="$BASE_DIR/breeze-desktoptheme/breeze"
      dt_overlay="$BASE_DIR/breeze-desktoptheme/breeze-light"
      lnf_src="$BASE_DIR/breeze-lookandfeel/org.kde.breeze"
      is_breeze_base=1
      ;;
    *)
      echo "Error: unknown base '$base'." >&2
      usage >&2
      exit 1
      ;;
  esac

  if [[ "$slug" == "base" || "$slug" == "scripts" || "$slug" == "docs" || "$slug" == "themes" ]]; then
    echo "Error: reserved name '$slug'." >&2
    exit 1
  fi

  mkdir -p "$THEMES_DIR"
  local target="$THEMES_DIR/$slug"
  if [[ -e "$target" ]]; then
    echo "Error: theme '$slug' already exists at $target." >&2
    exit 1
  fi

  local cs_dst="$target/color-schemes/$slug.colors"
  local dt_dst="$target/desktoptheme/$slug"
  local lnf_dst="$target/lookandfeel/local.$slug"

  mkdir -p "$target/color-schemes" "$dt_dst" "$lnf_dst"

  cp "$colors_src" "$cs_dst"
  if [[ "$is_breeze_base" -eq 1 && "$copy_svgs" -eq 0 ]]; then
    if [[ -n "$dt_overlay" ]]; then
      cp -a "$dt_overlay/." "$dt_dst/"
    else
      cp "$dt_src/plasmarc" "$dt_src/metadata.json.cmake" "$dt_dst/"
    fi
  else
    cp -a "$dt_src/." "$dt_dst/"
    if [[ -n "$dt_overlay" ]]; then
      cp -a "$dt_overlay/." "$dt_dst/"
    fi
  fi
  rm -f "$dt_dst/CMakeLists.txt" "$dt_dst/.gitignore"

  cp -a "$lnf_src/." "$lnf_dst/"
  rm -rf "$lnf_dst/Messages.sh" "$lnf_dst/contents/splash" "$lnf_dst/contents/previews" "$lnf_dst/contents/layouts"

  python3 - "$base" "$slug" "$display_name" "$cs_dst" "$dt_dst" "$lnf_dst" <<'PY'
import json
import os
import re
import shutil
import sys

base, slug, display_name, cs_path, dt_dir, lnf_dir = sys.argv[1:7]

def update_ini(path, updates):
    with open(path, "r", encoding="utf-8") as f:
        lines = f.read().splitlines(keepends=True)

    out = []
    section = None
    seen = {sec: set() for sec in updates}
    seen_sections = set()

    def flush_missing(sec):
        if sec not in updates:
            return
        for key, (val, _strip_loc) in updates[sec].items():
            if key not in seen[sec]:
                if out and not out[-1].endswith("\n"):
                    out[-1] += "\n"
                out.append(f"{key}={val}\n")
                seen[sec].add(key)

    for line in lines:
        stripped = line.strip()
        m_sec = re.match(r"^(\[.*\])\s*$", stripped)
        if m_sec:
            if section is not None:
                flush_missing(section)
            section = m_sec.group(1)
            seen_sections.add(section)
            out.append(line)
            continue

        if section in updates and "=" in line:
            key = line.split("=", 1)[0].strip()
            skip = False
            for target_key, (val, strip_loc) in updates[section].items():
                if strip_loc and re.match(rf"^{re.escape(target_key)}\[[^\]]+\]$", key):
                    skip = True
                    break
                if key == target_key:
                    out.append(f"{target_key}={val}\n")
                    seen[section].add(target_key)
                    skip = True
                    break
            if skip:
                continue

        out.append(line)

    if section is not None:
        flush_missing(section)

    missing = sorted(set(updates.keys()) - seen_sections)
    if missing:
        raise SystemExit(f"Error: missing required INI section(s) {missing} in {path}")

    with open(path, "w", encoding="utf-8") as f:
        f.writelines(out)

def update_metadata(src, dst, plugin_id, name, desc, version=None):
    with open(src, "r", encoding="utf-8") as f:
        data = json.load(f)
    for k in [k for k in data if k.startswith("Keywords[")]:
        del data[k]
    kplugin = data.setdefault("KPlugin", {})
    for k in [k for k in kplugin if k.startswith("Name[") or k.startswith("Description[")]:
        del kplugin[k]
    for author in kplugin.get("Authors", []):
        if isinstance(author, dict):
            for k in [k for k in author if k.startswith("Name[")]:
                del author[k]
    kplugin["Id"] = plugin_id
    kplugin["Name"] = name
    kplugin["Description"] = desc
    if version is not None:
        kplugin["Version"] = version
    with open(dst, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=4, ensure_ascii=False)
        f.write("\n")

# 1. Color scheme
update_ini(cs_path, {
    "[General]": {
        "Name": (display_name, True),
        "ColorScheme": (slug, False),
    }
})
shutil.copyfile(cs_path, os.path.join(lnf_dir, "contents", "colors"))

# 2. Plasma desktoptheme metadata.json.cmake -> metadata.json
dt_cmake = os.path.join(dt_dir, "metadata.json.cmake")
dt_json = os.path.join(dt_dir, "metadata.json")
update_metadata(
    dt_cmake,
    dt_json,
    plugin_id=slug,
    name=display_name,
    desc=f"Native Plasma theme based on {base}",
    version="1.0",
)
os.remove(dt_cmake)

# 3. Look and feel metadata.json + contents/defaults
lnf_json = os.path.join(lnf_dir, "metadata.json")
update_metadata(
    lnf_json,
    lnf_json,
    plugin_id=f"local.{slug}",
    name=display_name,
    desc=f"Native Global Theme based on {base}",
)
defaults_path = os.path.join(lnf_dir, "contents", "defaults")
update_ini(defaults_path, {
    "[kdeglobals][General]": {
        "ColorScheme": (slug, False),
    },
    "[plasmarc][Theme]": {
        "name": (slug, False),
    },
})
PY

  cp "$REPO_ROOT/scripts/install-template.sh" "$target/install.sh"
  chmod +x "$target/install.sh"

  cat <<EOF
Created native theme '$slug' (base: $base) at:
  $target

Edit:
  Colors:       themes/$slug/color-schemes/$slug.colors
  Plasma style: themes/$slug/desktoptheme/$slug/
  Global theme: themes/$slug/lookandfeel/local.$slug/

Install:
  ./themes/$slug/install.sh
  # or: ./scripts/theme.sh install $slug
EOF
}

cmd_install() {
  if [[ $# -lt 1 ]]; then
    usage >&2
    exit 1
  fi
  local slug="$1"
  shift
  validate_slug "$slug"

  local src="$THEMES_DIR/$slug"
  if [[ ! -d "$src" || "$slug" == "base" || "$slug" == "scripts" || "$slug" == "docs" || "$slug" == "themes" ]]; then
    echo "Error: theme '$slug' not found at $src." >&2
    exit 1
  fi
  if [[ ! -x "$src/install.sh" ]]; then
    echo "Error: standalone installer not found or not executable at $src/install.sh." >&2
    exit 1
  fi

  "$src/install.sh" "$@"
}

if [[ $# -lt 1 ]]; then
  usage >&2
  exit 1
fi

subcmd="$1"
shift
case "$subcmd" in
  list)
    cmd_list "$@"
    ;;
  new)
    cmd_new "$@"
    ;;
  install)
    cmd_install "$@"
    ;;
  -h|--help)
    usage
    ;;
  *)
    echo "Error: unknown subcommand '$subcmd'" >&2
    usage >&2
    exit 1
    ;;
esac
