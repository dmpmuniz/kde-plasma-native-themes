#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
THEME_NAME="$(basename "$SCRIPT_DIR")"
PREFIX="${XDG_DATA_HOME:-$HOME/.local/share}"
ONLY_SUBS=()

if [[ ! "$THEME_NAME" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; then
  echo "Error: invalid theme directory name '$THEME_NAME'." >&2
  exit 1
fi

usage() {
  cat <<EOF
Usage: $(basename "$0") [-h|--help] [--prefix <dir>] [--only <subvariant>]...

Install native KDE Plasma theme '$THEME_NAME' into <dir>
(defaults to \${XDG_DATA_HOME:-\$HOME/.local/share}).

Options:
  --prefix <dir>       Target XDG data directory.
  --only <subvariant>  Install only the named sub-variant (multi-variant themes only).
  -h, --help           Show this help message.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --prefix)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --prefix requires a directory argument." >&2
        exit 1
      fi
      PREFIX="$2"
      shift 2
      ;;
    --only)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --only requires a sub-variant name." >&2
        exit 1
      fi
      if [[ ! "$2" =~ ^[a-z0-9][a-z0-9_-]*$ ]]; then
        echo "Error: invalid sub-variant name '$2'." >&2
        exit 1
      fi
      ONLY_SUBS+=("$2")
      shift 2
      ;;
    *)
      echo "Error: unknown option '$1'" >&2
      usage >&2
      exit 1
      ;;
  esac
done

INSTALLED_CS=()
INSTALLED_DT=()
INSTALLED_LNF=()
INSTALLED_AUR=()
INSTALLED_WP=()

install_layer_dir() {
  local src_dir="$1"
  local dst_root="$2"
  local out_arr_name="$3"
  local item name dst
  mkdir -p "$dst_root"
  for item in "$src_dir"/*/; do
    [[ -d "$item" ]] || continue
    name="$(basename "$item")"
    dst="$dst_root/$name"
    rm -rf "$dst"
    mkdir -p "$dst"
    cp -a "$item/." "$dst/"
    eval "$out_arr_name+=(\"\$name\")"
  done
}

install_unit() {
  local unit_dir="$1"
  if [[ -d "$unit_dir/color-schemes" ]]; then
    mkdir -p "$PREFIX/color-schemes"
    local f
    for f in "$unit_dir"/color-schemes/*.colors; do
      [[ -f "$f" ]] || continue
      cp "$f" "$PREFIX/color-schemes/"
      INSTALLED_CS+=("$(basename "$f" .colors)")
    done
  fi
  if [[ -d "$unit_dir/desktoptheme" ]]; then
    install_layer_dir "$unit_dir/desktoptheme" "$PREFIX/plasma/desktoptheme" INSTALLED_DT
  fi
  if [[ -d "$unit_dir/lookandfeel" ]]; then
    install_layer_dir "$unit_dir/lookandfeel" "$PREFIX/plasma/look-and-feel" INSTALLED_LNF
  fi
  if [[ -d "$unit_dir/aurorae" ]]; then
    install_layer_dir "$unit_dir/aurorae" "$PREFIX/aurorae/themes" INSTALLED_AUR
  fi
  if [[ -d "$unit_dir/wallpapers" ]]; then
    install_layer_dir "$unit_dir/wallpapers" "$PREFIX/wallpapers" INSTALLED_WP
  fi
}

is_single_variant=0
if [[ -d "$SCRIPT_DIR/color-schemes" || -d "$SCRIPT_DIR/desktoptheme" || -d "$SCRIPT_DIR/lookandfeel" ]]; then
  is_single_variant=1
fi

if [[ "$is_single_variant" -eq 1 ]]; then
  if [[ ${#ONLY_SUBS[@]} -gt 0 ]]; then
    echo "Error: --only is only valid for multi-variant themes." >&2
    exit 1
  fi
  install_unit "$SCRIPT_DIR"
else
  # Shared top-level aurorae/ and wallpapers/ (installed even when --only is specified)
  if [[ -d "$SCRIPT_DIR/aurorae" ]]; then
    install_layer_dir "$SCRIPT_DIR/aurorae" "$PREFIX/aurorae/themes" INSTALLED_AUR
  fi
  if [[ -d "$SCRIPT_DIR/wallpapers" ]]; then
    install_layer_dir "$SCRIPT_DIR/wallpapers" "$PREFIX/wallpapers" INSTALLED_WP
  fi

  if [[ ${#ONLY_SUBS[@]} -gt 0 ]]; then
    for sub in "${ONLY_SUBS[@]}"; do
      if [[ ! -d "$SCRIPT_DIR/$sub" ]]; then
        echo "Error: sub-variant '$sub' not found in $SCRIPT_DIR." >&2
        exit 1
      fi
      install_unit "$SCRIPT_DIR/$sub"
    done
  else
    for sub_dir in "$SCRIPT_DIR"/*/; do
      [[ -d "$sub_dir" ]] || continue
      sub_name="$(basename "$sub_dir")"
      [[ "$sub_name" == "aurorae" ]] && continue
      if [[ -d "$sub_dir/color-schemes" || -d "$sub_dir/desktoptheme" || -d "$sub_dir/lookandfeel" ]]; then
        install_unit "$sub_dir"
      fi
    done
  fi
fi

echo "Installed '$THEME_NAME' into $PREFIX:"
[[ ${#INSTALLED_CS[@]} -gt 0 ]]  && echo "  color-schemes: ${INSTALLED_CS[*]}"
[[ ${#INSTALLED_DT[@]} -gt 0 ]]  && echo "  desktoptheme:  ${INSTALLED_DT[*]}"
[[ ${#INSTALLED_LNF[@]} -gt 0 ]] && echo "  look-and-feel: ${INSTALLED_LNF[*]}"
[[ ${#INSTALLED_AUR[@]} -gt 0 ]] && echo "  aurorae:       ${INSTALLED_AUR[*]}"
[[ ${#INSTALLED_WP[@]} -gt 0 ]]  && echo "  wallpapers:    ${INSTALLED_WP[*]}"

if [[ ${#INSTALLED_WP[@]} -gt 0 ]]; then
  echo
  echo "Apply wallpaper in KDE Plasma:"
  for wp in "${INSTALLED_WP[@]}"; do
    echo "  plasma-apply-wallpaperimage \"$PREFIX/wallpapers/$wp\""
  done
fi

if [[ ${#INSTALLED_LNF[@]} -gt 0 ]]; then
  echo
  echo "Apply in KDE Plasma:"
  for lnf in "${INSTALLED_LNF[@]}"; do
    echo "  plasma-apply-lookandfeel -a $lnf"
  done
fi
