#!/usr/bin/env bash
# pyro-danmaku release packager — builds dist/danmaku-<version>.tar.gz from tracked files.
# Rules:
#   - EXCLUDES dist/ (tracked release tarballs are never nested inside themselves)
#   - Packages exactly the tracked file list (git ls-files -z, core.quotePath=false)
#   - Wraps all entries under a single top-level directory `danmaku/`
set -euo pipefail
cd "$(dirname "$0")/.."
VER="$(sed -n 's/^[[:space:]]*version:[[:space:]]*"\([^"]*\)".*/\1/p' pyro-plugin.moon | head -n1)"
if [ -z "${VER}" ]; then
  echo "ERROR: could not read version from pyro-plugin.moon" >&2
  exit 1
fi
mkdir -p dist
OUT="dist/danmaku-${VER}.tar.gz"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
git -c core.quotePath=false ls-files -z | grep -zv '^dist/' > "$TMP"
tar czf "$OUT" --null -T "$TMP" --transform 's,^,danmaku/,'
echo "$OUT  $(stat -c%s "$OUT") bytes"
tar tzf "$OUT" | wc -l | xargs echo "entries:"
DIST_COUNT="$(tar tzf "$OUT" | grep -c '^danmaku/dist/' || true)"
echo "dist entries (must be 0): ${DIST_COUNT}"
if [ "${DIST_COUNT}" -ne 0 ]; then exit 1; fi
sha256sum "$OUT"
