#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE="$ROOT/.state"
OUTPUT="$STATE/wireguard-go-linux"
REPOSITORY="https://git.zx2c4.com/wireguard-go"
TAG="0.0.20250522"
COMMIT="f333402bd9cbe0f3eeb02507bd14e23d7d639280"

command -v go >/dev/null 2>&1 || {
  echo "Go is required to build the WireGuard userspace fallback." >&2
  exit 1
}

mkdir -p "$STATE"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone -q --depth 1 --branch "$TAG" "$REPOSITORY" "$work/wireguard-go"
actual="$(git -C "$work/wireguard-go" rev-parse HEAD)"
[[ "$actual" == "$COMMIT" ]] || {
  echo "Unexpected wireguard-go commit: $actual" >&2
  exit 1
}

(
  cd "$work/wireguard-go"
  GOOS=linux GOARCH=amd64 CGO_ENABLED=0 \
    go build -trimpath -o "$OUTPUT" .
)
chmod 700 "$OUTPUT"

echo "Built $OUTPUT from wireguard-go $TAG."
