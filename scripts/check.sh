#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
THEMES_DIR="$REPO_ROOT/themes"
TEMPLATE="$REPO_ROOT/scripts/install-template.sh"

echo "1. Checking shell syntax..."
for f in "$REPO_ROOT"/scripts/*.sh; do
  bash -n "$f"
done

THEMES=()
for d in "$THEMES_DIR"/*/; do
  [[ -d "$d" ]] || continue
  name="$(basename "$d")"
  [[ -f "$d/install.sh" ]] || continue
  THEMES+=("$name")
  bash -n "$d/install.sh"
done

echo "2. Checking theme installers match template..."
for name in "${THEMES[@]}"; do
  if ! cmp -s "$TEMPLATE" "$THEMES_DIR/$name/install.sh"; then
    echo "Error: themes/$name/install.sh differs from $TEMPLATE" >&2
    exit 1
  fi
done

echo "3. Checking metadata, Aurorae v2, layout cleanup, SVGs, and WCAG contrast..."
python3 - "$REPO_ROOT" "${THEMES[@]}" <<'PY'
import glob
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

repo_root = sys.argv[1]
theme_names = sys.argv[2:]

def lum(rgb_str):
    def chan(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = [int(x) for x in rgb_str.split(",")]
    return 0.2126 * chan(r) + 0.7152 * chan(g) + 0.0722 * chan(b)

def contrast(c1, c2):
    l1, l2 = sorted([lum(c1), lum(c2)], reverse=True)
    return (l1 + 0.05) / (l2 + 0.05)

def parse_ini(path):
    secs = {}
    cur = None
    with open(path, encoding="utf-8") as f:
        for line in f:
            s = line.strip()
            if s.startswith("[") and s.endswith("]"):
                cur = s
                secs.setdefault(cur, {})
            elif cur and "=" in s:
                k, v = s.split("=", 1)
                secs[cur][k.strip()] = v.strip()
    return secs

def check_svg_valid(svg_path):
    tree = ET.parse(svg_path)
    with open(svg_path, encoding="utf-8") as f:
        raw = f.read()
    rel = os.path.relpath(svg_path, repo_root)
    assert not re.search(r"</?ns\d+:", raw) and not re.search(r"\bns\d+:", raw), f"ns prefix mangled in {rel}"
    assert "<svg:svg" not in raw, f"<svg:svg> in {rel}"
    assert 'xmlns="http://www.w3.org/2000/svg"' in raw, f"missing default svg xmlns in {rel}"
    assert "rgba(" not in raw, f"forbidden rgba() in {rel} (QtSvg renders it as black)"
    return tree.getroot()

def check_aurorae_dir(aur_root):
    for name in sorted(os.listdir(aur_root)):
        adir = os.path.join(aur_root, name)
        if not os.path.isdir(adir):
            continue
        assert os.path.isfile(os.path.join(adir, "metadata.desktop")), f"Missing metadata.desktop in {adir}"
        assert os.path.isfile(os.path.join(adir, f"{name}rc")), f"Missing {name}rc in {adir}"
        dec_root = check_svg_valid(os.path.join(adir, "decoration.svg"))
        dec_ids = {el.attrib.get("id") for el in dec_root.iter()}
        for pfx in ("decoration", "decoration-inactive", "decoration-maximized", "decoration-maximized-inactive", "mask"):
            for part in ("center", "top", "bottom", "left", "right", "topleft", "topright", "bottomleft", "bottomright"):
                assert f"{pfx}-{part}" in dec_ids, f"{adir}/decoration.svg missing {pfx}-{part}"
        # Verify decoration.svg primary group bounds match rc [Layout] metrics 1:1
        rc = parse_ini(os.path.join(adir, f"{name}rc"))["[Layout]"]
        by_id = {el.attrib.get("id"): el for el in dec_root.iter() if "id" in el.attrib}
        def g_span(gid, axis):
            g = by_id[gid]
            lo, hi = float("inf"), float("-inf")
            for r in g.findall("{http://www.w3.org/2000/svg}rect"):
                pos = float(r.attrib.get("x" if axis == "x" else "y", 0))
                sz = float(r.attrib.get("width" if axis == "x" else "height", 0))
                lo, hi = min(lo, pos), max(hi, pos + sz)
            return round(hi - lo)
        exp_top = int(rc["PaddingTop"]) + int(rc["TitleEdgeTop"]) + int(rc["TitleHeight"]) + int(rc["TitleEdgeBottom"])
        exp_mtop = int(rc["TitleEdgeTopMaximized"]) + int(rc["TitleHeight"]) + int(rc["TitleEdgeBottomMaximized"])
        exp_left = int(rc["PaddingLeft"]) + int(rc["BorderLeft"])
        exp_right = int(rc["PaddingRight"]) + int(rc["BorderRight"])
        exp_bot = int(rc["PaddingBottom"]) + int(rc["BorderBottom"])
        assert g_span("decoration-top", "y") == exp_top, f"{adir}: decoration-top height != {exp_top}"
        assert g_span("decoration-maximized-top", "y") == exp_mtop, f"{adir}: decoration-maximized-top height != {exp_mtop}"
        assert g_span("decoration-left", "x") == exp_left, f"{adir}: decoration-left width != {exp_left}"
        assert g_span("decoration-right", "x") == exp_right, f"{adir}: decoration-right width != {exp_right}"
        assert g_span("decoration-bottom", "y") == exp_bot, f"{adir}: decoration-bottom height != {exp_bot}"
        if name.startswith("greybird"):
            for gid, exp_y in (
                ("decoration-top", 11),
                ("decoration-inactive-top", 11),
                ("decoration-maximized-top", 0),
                ("decoration-maximized-inactive-top", 0),
            ):
                rects = by_id[gid].findall("{http://www.w3.org/2000/svg}rect")
                assert any(
                    float(r.attrib.get("y", -1)) == exp_y
                    and float(r.attrib.get("height", 0)) >= 26
                    and "url(#grad-" in r.attrib.get("fill", "")
                    and float(r.attrib.get("fill-opacity", 1)) == 1.0
                    for r in rects
                ), f"{adir}: {gid} missing opaque grad rect at y={exp_y} (height>=26)"
        for btn in ("close", "maximize", "restore", "minimize"):
            broot = check_svg_valid(os.path.join(adir, f"{btn}.svg"))
            bids = {el.attrib.get("id") for el in broot.iter()}
            for st in ("active-center", "hover-center", "pressed-center", "inactive-center"):
                assert st in bids, f"{adir}/{btn}.svg missing {st}"

def check_wallpapers_dir(wp_root):
    for wp_id in sorted(os.listdir(wp_root)):
        wp_dir = os.path.join(wp_root, wp_id)
        if not os.path.isdir(wp_dir):
            continue
        meta_path = os.path.join(wp_dir, "metadata.json")
        raw = open(meta_path, encoding="utf-8").read()
        assert "@KF" not in raw, f"{meta_path}: leftover @KF placeholder"
        data = json.loads(raw)
        assert "KPackageStructure" not in data, f"{meta_path}: wallpaper image packages must not set KPackageStructure (Plasma/Wallpaper is for QML plugins)"
        kp = data["KPlugin"]
        assert kp["Id"] == wp_id, f"{meta_path}: Id={kp.get('Id')} != {wp_id}"
        assert not any(k.startswith(("Name[", "Description[")) for k in kp), f"{meta_path}: leftover localized keys"
        imgs_dir = os.path.join(wp_dir, "contents", "images")
        assert os.path.isdir(imgs_dir), f"{wp_dir}: missing contents/images"
        imgs = [f for f in os.listdir(imgs_dir) if os.path.isfile(os.path.join(imgs_dir, f))]
        assert imgs, f"{wp_dir}: contents/images is empty"
        for svg_path in glob.glob(os.path.join(wp_dir, "contents", "images*", "*.svg")):
            check_svg_valid(svg_path)

def check_unit(unit_dir, label):
    # desktoptheme
    dt_root = os.path.join(unit_dir, "desktoptheme")
    dt_ids = []
    if os.path.isdir(dt_root):
        for dt_id in sorted(os.listdir(dt_root)):
            dt_dir = os.path.join(dt_root, dt_id)
            if not os.path.isdir(dt_dir):
                continue
            dt_ids.append(dt_id)
            meta_path = os.path.join(dt_dir, "metadata.json")
            raw = open(meta_path, encoding="utf-8").read()
            assert "@KF" not in raw, f"{meta_path}: leftover @KF placeholder"
            data = json.loads(raw)
            assert not any(k.startswith("Keywords[") for k in data), f"{meta_path}: leftover Keywords[*]"
            kp = data["KPlugin"]
            assert kp["Id"] == dt_id, f"{meta_path}: Id={kp.get('Id')} != {dt_id}"
            assert not any(k.startswith(("Name[", "Description[")) for k in kp), f"{meta_path}: leftover localized keys"
            for author in kp.get("Authors", []):
                if isinstance(author, dict):
                    assert not any(k.startswith("Name[") for k in author), f"{meta_path}: leftover Authors[].Name[*]"
            for svg_path in glob.glob(os.path.join(dt_dir, "**", "*.svg"), recursive=True):
                check_svg_valid(svg_path)
                if dt_id.startswith("greybird"):
                    raw_svg = open(svg_path, encoding="utf-8").read()
                    assert "current-color-scheme" in raw_svg, f"{svg_path}: missing current-color-scheme CSS"
            if os.path.isfile(os.path.join(dt_dir, "widgets/panel-background.svg")):
                assert os.path.isfile(os.path.join(dt_dir, "translucent/widgets/panel-background.svg")), f"{dt_dir}: missing translucent/widgets/panel-background.svg"
            if os.path.isfile(os.path.join(dt_dir, "dialogs/background.svg")):
                assert os.path.isfile(os.path.join(dt_dir, "translucent/dialogs/background.svg")), f"{dt_dir}: missing translucent/dialogs/background.svg"
            if dt_id.startswith("greybird"):
                for surf in (
                    "dialogs/background.svg",
                    "translucent/dialogs/background.svg",
                    "widgets/panel-background.svg",
                    "translucent/widgets/panel-background.svg",
                    "widgets/tooltip.svg",
                    "translucent/widgets/tooltip.svg",
                    "widgets/plasmoidheading.svg",
                ):
                    spath = os.path.join(dt_dir, surf)
                    if os.path.isfile(spath):
                        sraw = open(spath, encoding="utf-8").read()
                        assert "opacity:0.9" not in sraw and 'opacity="0.9' not in sraw, f"{spath}: translucent opacity 0.9* found"
                        if surf.endswith("panel-background.svg") and 'id="greybird-top-sheen"' in sraw:
                            assert sraw.index('id="greybird-top-sheen"') > sraw.index('id="rect4152"'), f"{spath}: greybird-top-sheen painted behind rect4152"
            cpath = os.path.join(dt_dir, "colors")
            if os.path.isfile(cpath):
                ini = parse_ini(cpath)
                for sec, min_r in (("[Colors:Window]", 7.0), ("[Colors:View]", 7.0), ("[Colors:Button]", 7.0), ("[Colors:Selection]", 4.5)):
                    cr = contrast(ini[sec]["ForegroundNormal"], ini[sec]["BackgroundNormal"])
                    assert cr >= min_r, f"{cpath} {sec}: contrast {cr:.2f}:1 < {min_r}:1"

    # color-schemes
    cs_root = os.path.join(unit_dir, "color-schemes")
    cs_ids = []
    if os.path.isdir(cs_root):
        for cf in sorted(glob.glob(os.path.join(cs_root, "*.colors"))):
            cs_ids.append(os.path.splitext(os.path.basename(cf))[0])
            ini = parse_ini(cf)
            for sec, min_r in (("[Colors:Window]", 7.0), ("[Colors:View]", 7.0), ("[Colors:Button]", 7.0), ("[Colors:Selection]", 4.5)):
                cr = contrast(ini[sec]["ForegroundNormal"], ini[sec]["BackgroundNormal"])
                assert cr >= min_r, f"{cf} {sec}: contrast {cr:.2f}:1 < {min_r}:1"

    # lookandfeel
    lnf_root = os.path.join(unit_dir, "lookandfeel")
    if os.path.isdir(lnf_root):
        for lnf_id in sorted(os.listdir(lnf_root)):
            lnf_dir = os.path.join(lnf_root, lnf_id)
            if not os.path.isdir(lnf_dir):
                continue
            assert not os.path.exists(os.path.join(lnf_dir, "contents/splash")), f"{label}: unexpected contents/splash"
            prev_png = os.path.join(lnf_dir, "contents/previews/preview.png")
            prev_jpg = os.path.join(lnf_dir, "contents/previews/fullscreenpreview.jpg")
            assert os.path.isfile(prev_png), f"{label}: missing contents/previews/preview.png"
            assert os.path.isfile(prev_jpg), f"{label}: missing contents/previews/fullscreenpreview.jpg"
            prev_bytes = open(prev_png, "rb").read()
            full_bytes = open(prev_jpg, "rb").read()
            assert prev_bytes.startswith(b"\x89PNG\r\n\x1a\n"), f"{prev_png}: not a valid PNG"
            assert full_bytes.startswith(b"\xff\xd8\xff"), f"{prev_jpg}: not a valid JPEG"
            for up_prev in glob.glob(os.path.join(repo_root, "base", "*", "lookandfeel", "*", "contents", "previews", "preview.png")):
                assert prev_bytes != open(up_prev, "rb").read(), f"{prev_png}: identical to upstream {up_prev}"
            for up_full in glob.glob(os.path.join(repo_root, "base", "*", "lookandfeel", "*", "contents", "previews", "fullscreenpreview.jpg")):
                assert full_bytes != open(up_full, "rb").read(), f"{prev_jpg}: identical to upstream {up_full}"
            if not label.startswith("greybird"):
                assert not os.path.exists(os.path.join(lnf_dir, "contents/layouts")), f"{label}: unexpected contents/layouts"
            meta_path = os.path.join(lnf_dir, "metadata.json")
            raw = open(meta_path, encoding="utf-8").read()
            assert "@KF" not in raw, f"{meta_path}: leftover @KF placeholder"
            data = json.loads(raw)
            assert not any(k.startswith("Keywords[") for k in data), f"{meta_path}: leftover Keywords[*]"
            kp = data["KPlugin"]
            assert kp["Id"] == lnf_id, f"{meta_path}: Id={kp.get('Id')} != {lnf_id}"
            assert not any(k.startswith(("Name[", "Description[")) for k in kp), f"{meta_path}: leftover localized keys"
            for author in kp.get("Authors", []):
                if isinstance(author, dict):
                    assert not any(k.startswith("Name[") for k in author), f"{meta_path}: leftover Authors[].Name[*]"
            defaults = parse_ini(os.path.join(lnf_dir, "contents", "defaults"))
            cs_name = defaults["[kdeglobals][General]"]["ColorScheme"]
            assert cs_name in cs_ids, f"{label}: ColorScheme mismatch"
            assert defaults["[plasmarc][Theme]"]["name"] in dt_ids, f"{label}: plasmarc name mismatch"
            assert defaults["[kdeglobals][KDE]"].get("widgetStyle"), f"{label}: missing widgetStyle"
            lnf_colors = os.path.join(lnf_dir, "contents", "colors")
            cs_file = os.path.join(cs_root, f"{cs_name}.colors")
            assert os.path.isfile(lnf_colors), f"{label}: missing lookandfeel contents/colors"
            assert open(lnf_colors, "rb").read() == open(cs_file, "rb").read(), f"{lnf_colors}: out of sync with {cs_file}"
            for sec, kv in defaults.items():
                for k, v in kv.items():
                    if k.lower().endswith("font"):
                        parts = [p.strip() for p in v.split(",")]
                        if len(parts) == 10:
                            assert int(parts[4]) <= 99, f"{label} {sec} {k}: 10-field QFont weight {parts[4]} > 99 (use 50/75)"

    if os.path.isdir(os.path.join(unit_dir, "aurorae")):
        check_aurorae_dir(os.path.join(unit_dir, "aurorae"))
    if os.path.isdir(os.path.join(unit_dir, "wallpapers")):
        check_wallpapers_dir(os.path.join(unit_dir, "wallpapers"))

def check_frontmatter(path):
    assert os.path.isfile(path), f"Missing {path}"
    with open(path, encoding="utf-8") as f:
        text = f.read()
    m = re.match(r"\A---\n(.+?)\n---\n", text, re.DOTALL)
    assert m and ":" in m.group(1), f"{path}: missing or invalid YAML frontmatter"

check_frontmatter(os.path.join(repo_root, "AGENTS.md"))
for name in theme_names:
    check_frontmatter(os.path.join(repo_root, "themes", name, "AGENTS.md"))

doc_files = [
    os.path.join(repo_root, "README.md"),
    os.path.join(repo_root, "AGENTS.md"),
    *sorted(glob.glob(os.path.join(repo_root, "docs", "*.md"))),
    *sorted(glob.glob(os.path.join(repo_root, "themes", "*", "AGENTS.md"))),
]
for doc in doc_files:
    if os.path.isfile(doc):
        with open(doc, encoding="utf-8") as f:
            assert "file://" not in f.read(), f"{doc}: contains local file:// link"

checked_units = []
for name in theme_names:
    tdir = os.path.join(repo_root, "themes", name)
    if os.path.isdir(os.path.join(tdir, "aurorae")):
        check_aurorae_dir(os.path.join(tdir, "aurorae"))
    if os.path.isdir(os.path.join(tdir, "wallpapers")):
        check_wallpapers_dir(os.path.join(tdir, "wallpapers"))
    is_single = any(os.path.isdir(os.path.join(tdir, s)) for s in ("color-schemes", "desktoptheme", "lookandfeel"))
    if is_single:
        check_unit(tdir, name)
        checked_units.append(name)
    else:
        for sub in sorted(os.listdir(tdir)):
            sdir = os.path.join(tdir, sub)
            if sub == "aurorae" or not os.path.isdir(sdir):
                continue
            if any(os.path.isdir(os.path.join(sdir, s)) for s in ("color-schemes", "desktoptheme", "lookandfeel")):
                check_unit(sdir, f"{name}/{sub}")
                checked_units.append(f"{name}/{sub}")

print(f"   checked {len(checked_units)} theme unit(s): {', '.join(checked_units)}")
PY

echo "4. Testing install.sh dry installs, --only dark, and theme.sh new..."
TMP_DIR="$(mktemp -d)"
TMP_ONLY="$(mktemp -d)"
TEST_MIN="tmp-check-min"
TEST_SVG="tmp-check-svg"
cleanup() {
  rm -rf "$TMP_DIR" "$TMP_ONLY" "$THEMES_DIR/$TEST_MIN" "$THEMES_DIR/$TEST_SVG"
}
trap cleanup EXIT

for name in "${THEMES[@]}"; do
  "$THEMES_DIR/$name/install.sh" --prefix "$TMP_DIR" >/dev/null
done
test -f "$TMP_DIR/color-schemes/air-dark.colors"
test -f "$TMP_DIR/color-schemes/greybird.colors"
test -f "$TMP_DIR/color-schemes/greybird-dark.colors"
test -f "$TMP_DIR/plasma/look-and-feel/local.air-dark/contents/previews/preview.png"
test -f "$TMP_DIR/plasma/look-and-feel/local.air-dark/contents/previews/fullscreenpreview.jpg"
test -f "$TMP_DIR/plasma/look-and-feel/local.greybird/contents/previews/preview.png"
test -f "$TMP_DIR/plasma/look-and-feel/local.greybird/contents/previews/fullscreenpreview.jpg"
test -f "$TMP_DIR/plasma/look-and-feel/local.greybird-dark/contents/previews/preview.png"
test -f "$TMP_DIR/plasma/look-and-feel/local.greybird-dark/contents/previews/fullscreenpreview.jpg"
test -f "$TMP_DIR/aurorae/themes/greybird-light/metadata.desktop"
test -f "$TMP_DIR/aurorae/themes/greybird-dark/metadata.desktop"
test -f "$TMP_DIR/wallpapers/GreybirdXfce/metadata.json"

# Multi-variant --only dark must still install shared aurorae and wallpapers
"$THEMES_DIR/greybird/install.sh" --only dark --prefix "$TMP_ONLY" >/dev/null
test -f "$TMP_ONLY/color-schemes/greybird-dark.colors"
test ! -e "$TMP_ONLY/color-schemes/greybird.colors"
test -f "$TMP_ONLY/aurorae/themes/greybird-dark/metadata.desktop"
test -f "$TMP_ONLY/wallpapers/GreybirdXfce/metadata.json"

# Reject invalid/reserved slugs
if "$REPO_ROOT/scripts/theme.sh" new breeze-dark "../bad" >/dev/null 2>&1; then
  echo "Error: theme.sh accepted invalid slug" >&2
  exit 1
fi
if "$REPO_ROOT/scripts/theme.sh" new breeze-dark "base" >/dev/null 2>&1; then
  echo "Error: theme.sh accepted reserved name 'base'" >&2
  exit 1
fi

# Default breeze-dark theme must copy 0 SVGs
"$REPO_ROOT/scripts/theme.sh" new breeze-dark "$TEST_MIN" "Check Min" >/dev/null
min_svgs="$(find "$THEMES_DIR/$TEST_MIN/desktoptheme/$TEST_MIN" -name '*.svg' | wc -l)"
if [[ "$min_svgs" -ne 0 ]]; then
  echo "Error: expected 0 SVGs in minimal breeze-dark theme, got $min_svgs" >&2
  exit 1
fi

# --copy-svgs must copy all 120 Breeze SVGs
"$REPO_ROOT/scripts/theme.sh" new --copy-svgs breeze-dark "$TEST_SVG" "Check SVG" >/dev/null
full_svgs="$(find "$THEMES_DIR/$TEST_SVG/desktoptheme/$TEST_SVG" -name '*.svg' | wc -l)"
if [[ "$full_svgs" -ne 120 ]]; then
  echo "Error: expected 120 SVGs with --copy-svgs, got $full_svgs" >&2
  exit 1
fi

echo "All checks passed."
