#!/usr/bin/env bash
set -euo pipefail

BREEZE_URL="https://invent.kde.org/plasma/breeze.git"
OXYGEN_URL="https://invent.kde.org/plasma/oxygen.git"
LIBPLASMA_URL="https://invent.kde.org/plasma/libplasma.git"
PLASMA_WORKSPACE_URL="https://invent.kde.org/plasma/plasma-workspace.git"

DO_MERGE=0
REF_ARG=""

usage() {
  cat <<'EOF'
Usage: sync-upstream.sh [-h|--help] [--merge] [ref]

Sync the local 'upstream' branch with official KDE Invent theme sources:
  - plasma/breeze           -> base/breeze/
  - plasma/oxygen           -> base/oxygen/
  - plasma/libplasma        -> base/breeze-desktoptheme/ (sparse: breeze, breeze-dark, breeze-light)
  - plasma/plasma-workspace -> base/breeze-lookandfeel/ (sparse: lookandfeel/)

Options:
  --merge     Merge 'upstream' into the current branch after syncing (requires clean tree).
  -h, --help  Show this help message.

Arguments:
  ref         Git branch or tag to fetch from all 4 repos.
              Defaults to REF in UPSTREAM.lock (fallback: Plasma/6.8).
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --merge)
      DO_MERGE=1
      shift
      ;;
    -*)
      echo "Error: unknown option '$1'" >&2
      usage >&2
      exit 1
      ;;
    *)
      if [[ -n "$REF_ARG" ]]; then
        echo "Error: unexpected extra argument '$1'" >&2
        usage >&2
        exit 1
      fi
      REF_ARG="$1"
      shift
      ;;
  esac
done

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

if ! git -C "$REPO_ROOT" show-ref --verify --quiet refs/heads/upstream; then
  echo "Error: local branch 'upstream' does not exist." >&2
  exit 1
fi

CURRENT_BRANCH="$(git -C "$REPO_ROOT" symbolic-ref --quiet --short HEAD || true)"
if [[ "$CURRENT_BRANCH" == "upstream" ]]; then
  echo "Error: currently on 'upstream'. Switch to 'main' (or another working branch) before syncing." >&2
  exit 1
fi

if [[ "$DO_MERGE" -eq 1 && -n "$(git -C "$REPO_ROOT" status --porcelain)" ]]; then
  echo "Warning: working tree is dirty; refusing to merge 'upstream'. Commit or stash changes first." >&2
  exit 1
fi

DEFAULT_REF="Plasma/6.8"
if [[ -f "$REPO_ROOT/UPSTREAM.lock" ]]; then
  LOCK_REF="$(sed -n 's/^REF=//p' "$REPO_ROOT/UPSTREAM.lock" | head -n 1)"
  if [[ -n "$LOCK_REF" ]]; then
    DEFAULT_REF="$LOCK_REF"
  fi
fi
REF="${REF_ARG:-$DEFAULT_REF}"

TMPDIR="$(mktemp -d)"
WT_DIR="$TMPDIR/worktree-upstream"
CLONES_DIR="$TMPDIR/clones"
mkdir -p "$CLONES_DIR"

cleanup() {
  if [[ -d "$WT_DIR" ]]; then
    git -C "$REPO_ROOT" worktree remove --force "$WT_DIR" >/dev/null 2>&1 || true
  fi
  rm -rf "$TMPDIR"
}
trap cleanup EXIT

echo "Syncing upstream from official KDE Invent repositories (ref: $REF)..."

git clone --depth=1 --filter=blob:none --no-checkout --branch "$REF" --single-branch "$BREEZE_URL" "$CLONES_DIR/breeze"
git -C "$CLONES_DIR/breeze" sparse-checkout init --no-cone
git -C "$CLONES_DIR/breeze" sparse-checkout set \
  /CMakeLists.txt \
  /BreezeConfig.cmake.in \
  /README.md \
  /LICENSES/ \
  /cmake/ \
  /colors/ \
  /kdecoration/ \
  /kstyle/ \
  /libbreezecommon/ \
  /misc/
git -C "$CLONES_DIR/breeze" checkout

git clone --depth=1 --filter=blob:none --no-checkout --branch "$REF" --single-branch "$OXYGEN_URL" "$CLONES_DIR/oxygen"
git -C "$CLONES_DIR/oxygen" sparse-checkout init --no-cone
git -C "$CLONES_DIR/oxygen" sparse-checkout set \
  /CMakeLists.txt \
  /README.md \
  /LICENSES/ \
  /color-schemes/ \
  /desktoptheme/ \
  /kdecoration/ \
  /kstyle/ \
  /liboxygen/ \
  /lookandfeel/
git -C "$CLONES_DIR/oxygen" checkout

git clone --depth=1 --filter=blob:none --no-checkout --branch "$REF" --single-branch "$LIBPLASMA_URL" "$CLONES_DIR/libplasma"
git -C "$CLONES_DIR/libplasma" sparse-checkout init --no-cone
git -C "$CLONES_DIR/libplasma" sparse-checkout set \
  /src/desktoptheme/CMakeLists.txt \
  /src/desktoptheme/breeze/ \
  /src/desktoptheme/breeze-dark/ \
  /src/desktoptheme/breeze-light/
git -C "$CLONES_DIR/libplasma" checkout

git clone --depth=1 --filter=blob:none --no-checkout --branch "$REF" --single-branch "$PLASMA_WORKSPACE_URL" "$CLONES_DIR/plasma-workspace"
git -C "$CLONES_DIR/plasma-workspace" sparse-checkout init --cone
git -C "$CLONES_DIR/plasma-workspace" sparse-checkout set lookandfeel
git -C "$CLONES_DIR/plasma-workspace" checkout

BREEZE_SHA="$(git -C "$CLONES_DIR/breeze" rev-parse HEAD)"
OXYGEN_SHA="$(git -C "$CLONES_DIR/oxygen" rev-parse HEAD)"
LIBPLASMA_SHA="$(git -C "$CLONES_DIR/libplasma" rev-parse HEAD)"
PLASMA_WORKSPACE_SHA="$(git -C "$CLONES_DIR/plasma-workspace" rev-parse HEAD)"

rm -rf "$CLONES_DIR/breeze/.git" "$CLONES_DIR/oxygen/.git"

git -C "$REPO_ROOT" worktree add -q "$WT_DIR" upstream

rm -rf \
  "$WT_DIR/base/breeze" \
  "$WT_DIR/base/oxygen" \
  "$WT_DIR/base/breeze-desktoptheme" \
  "$WT_DIR/base/breeze-lookandfeel"
mkdir -p \
  "$WT_DIR/base/breeze" \
  "$WT_DIR/base/oxygen" \
  "$WT_DIR/base/breeze-desktoptheme" \
  "$WT_DIR/base/breeze-lookandfeel"

cp -a "$CLONES_DIR/breeze/." "$WT_DIR/base/breeze/"
cp -a "$CLONES_DIR/oxygen/." "$WT_DIR/base/oxygen/"
cp -a "$CLONES_DIR/libplasma/src/desktoptheme/." "$WT_DIR/base/breeze-desktoptheme/"
cp -a "$CLONES_DIR/plasma-workspace/lookandfeel/." "$WT_DIR/base/breeze-lookandfeel/"

cat > "$WT_DIR/UPSTREAM.lock" <<EOF
REF=$REF
BREEZE_URL=$BREEZE_URL
BREEZE_SHA=$BREEZE_SHA
OXYGEN_URL=$OXYGEN_URL
OXYGEN_SHA=$OXYGEN_SHA
LIBPLASMA_URL=$LIBPLASMA_URL
LIBPLASMA_SHA=$LIBPLASMA_SHA
PLASMA_WORKSPACE_URL=$PLASMA_WORKSPACE_URL
PLASMA_WORKSPACE_SHA=$PLASMA_WORKSPACE_SHA
EOF

git -C "$WT_DIR" add -A

COMMIT_OPTS=()
if ! git -C "$REPO_ROOT" config user.name >/dev/null 2>&1; then
  COMMIT_OPTS+=(-c user.name="KDE Upstream Sync")
fi
if ! git -C "$REPO_ROOT" config user.email >/dev/null 2>&1; then
  COMMIT_OPTS+=(-c user.email="upstream-sync@local")
fi

if git -C "$WT_DIR" diff --cached --quiet; then
  echo "Upstream is already up to date ($REF)."
  git -C "$REPO_ROOT" worktree remove "$WT_DIR"
  exit 0
else
  git -C "$WT_DIR" "${COMMIT_OPTS[@]}" commit -q -m "Sync official KDE $REF themes and engines

- breeze: $BREEZE_SHA
- oxygen: $OXYGEN_SHA
- libplasma (desktoptheme): $LIBPLASMA_SHA
- plasma-workspace (lookandfeel): $PLASMA_WORKSPACE_SHA"
  echo "Updated branch 'upstream' ($REF)."
fi

git -C "$REPO_ROOT" worktree remove "$WT_DIR"

if [[ "$DO_MERGE" -eq 1 ]]; then
  git -C "$REPO_ROOT" "${COMMIT_OPTS[@]}" merge upstream
else
  echo "Run 'git merge upstream' to pull updates into your branch."
fi
