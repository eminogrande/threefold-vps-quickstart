#!/usr/bin/env bash
set -euo pipefail

VERSION="v0.6.1"
REPO="threefoldtech/grid_agent"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PREFIX="${PREFIX:-$HOME/.local/bin}"
CHECKSUMS="$ROOT/scripts/tfcmd-sha256.txt"

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) asset="tfcmd-darwin-arm64" ;;
  Darwin-x86_64) asset="tfcmd-darwin-amd64" ;;
  Linux-x86_64) asset="tfcmd-linux-amd64" ;;
  *) echo "Unsupported platform for the pinned tfcmd release." >&2; exit 1 ;;
esac

expected="$(awk -v asset="$asset" '$2 == asset {print $1}' "$CHECKSUMS")"
[[ -n "$expected" ]] || { echo "Missing checksum for $asset." >&2; exit 1; }

mkdir -p "$PREFIX"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

curl -fsSL \
  "https://github.com/$REPO/releases/download/$VERSION/$asset" \
  -o "$tmp"

if command -v shasum >/dev/null 2>&1; then
  actual="$(shasum -a 256 "$tmp" | awk '{print $1}')"
else
  actual="$(sha256sum "$tmp" | awk '{print $1}')"
fi

[[ "$actual" == "$expected" ]] || {
  echo "Checksum mismatch for $asset." >&2
  exit 1
}

install -m 700 "$tmp" "$PREFIX/tfcmd"
install -m 700 "$ROOT/bin/tfcmd-login" "$PREFIX/tfcmd-login"
install -m 700 "$ROOT/bin/tfcmd-secure" "$PREFIX/tfcmd-secure"

"$PREFIX/tfcmd" version
echo "Installed tfcmd, tfcmd-login, and tfcmd-secure in $PREFIX."
