#!/usr/bin/env bash
# Usage: ./scripts/build.sh rootless|roothide|all
# Needs THEOS_ROOTLESS (theos/theos) and THEOS_ROOTHIDE (roothide/theos) checkouts.
set -euo pipefail
cd "$(dirname "$0")/.."
build() {
  local scheme="$1" theos
  case "$scheme" in
    rootless) theos="${THEOS_ROOTLESS:?set THEOS_ROOTLESS}" ;;
    roothide) theos="${THEOS_ROOTHIDE:?set THEOS_ROOTHIDE}" ;;
    *) echo "unknown scheme $scheme"; exit 2 ;;
  esac
  echo "== $scheme (THEOS=$theos, commit $(git -C "$theos" rev-parse --short HEAD 2>/dev/null || echo ?))"
  rm -rf .theos packages "dist/$scheme"; mkdir -p "dist/$scheme"
  make clean THEOS="$theos" THEOS_PACKAGE_SCHEME="$scheme" >/dev/null || true
  make package THEOS="$theos" THEOS_PACKAGE_SCHEME="$scheme" DEBUG=0 FINALPACKAGE=1 ARCHS="arm64 arm64e"
  mv packages/*.deb "dist/$scheme/"
  # verify: both slices present in every Mach-O
  local tmp; tmp="$(mktemp -d)"
  for deb in dist/$scheme/*.deb; do
    (cd "$tmp" && ar x "$OLDPWD/$deb" && mkdir -p root ctl && tar xf data.tar.* -C root && tar xf control.tar.* -C ctl && cat ctl/control)
    find "$tmp/root" -type f \( -name '*.dylib' -o -perm -111 \) | while read -r f; do
      if file "$f" | grep -q Mach-O; then
        archs="$(lipo -archs "$f")"; echo "  $f -> $archs"
        [[ "$archs" == *arm64e* && "$archs" == *arm64* ]] || { echo "missing slice in $f"; exit 1; }
      fi
    done
    shasum -a 256 "$deb"
  done
  rm -rf "$tmp"
}
case "${1:-all}" in
  all) build rootless; build roothide ;;
  *) build "$1" ;;
esac
