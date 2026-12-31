#!/bin/sh
# Installs the repo's sanitization hooks via core.hooksPath (per clone).
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
TOP=$(git -C "$ROOT" rev-parse --show-toplevel)
TOP=$(CDPATH= cd -- "$TOP" && pwd -P)
[ "$ROOT" = "$TOP" ] || { echo "Run from the repository's own checkout." >&2; exit 1; }
if configured=$(git -C "$ROOT" config --get core.hooksPath); then
  if [ "$configured" = hooks ]; then
    echo "Already configured: core.hooksPath -> hooks"
    exit 0
  fi
  echo "Existing core.hooksPath was preserved. Integrate hooks/pre-commit manually." >&2
  exit 1
else
  status=$?
  [ "$status" -eq 1 ] || exit "$status"
fi

# Setting hooksPath would disable existing hooks in Git's default directory.
COMMON_DIR=$(git -C "$ROOT" rev-parse --path-format=absolute --git-common-dir)
DEFAULT_HOOKS="$COMMON_DIR/hooks"
if [ -L "$DEFAULT_HOOKS" ] || { [ -e "$DEFAULT_HOOKS" ] && { [ ! -d "$DEFAULT_HOOKS" ] || [ ! -r "$DEFAULT_HOOKS" ] || [ ! -x "$DEFAULT_HOOKS" ]; }; }; then
  echo "Existing Git hook directory was preserved. Integrate hooks/pre-commit manually." >&2
  exit 1
fi
for hook in "$DEFAULT_HOOKS"/*; do
  [ -e "$hook" ] || [ -L "$hook" ] || continue
  case "$hook" in
    *.sample) continue ;;
  esac
  echo "Existing Git hooks were preserved. Integrate hooks/pre-commit manually." >&2
  exit 1
done

git -C "$ROOT" config --local core.hooksPath hooks
echo "Installed: core.hooksPath -> hooks"
echo "Sanitization hooks are now configured for this clone."
