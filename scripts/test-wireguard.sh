#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${1:-$ROOT/.state/wg0split.conf}"
SERVER_IP="${WG_SERVER_IP:-10.66.66.1}"

[[ "$(id -u)" -eq 0 ]] || { echo "Run with sudo." >&2; exit 1; }
[[ -f "$CONFIG" ]] || { echo "WireGuard client config not found." >&2; exit 1; }
command -v wg-quick >/dev/null 2>&1 || {
  echo "Install wireguard-tools first." >&2
  exit 1
}

cleanup() {
  wg-quick down "$CONFIG" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

wg-quick down "$CONFIG" >/dev/null 2>&1 || true
wg-quick up "$CONFIG"
sleep 3
ping -c 5 -W 2000 "$SERVER_IP"
interface="$(wg show interfaces | awk '{print $NF}')"
[[ -n "$interface" ]] && wg show "$interface"

echo "PASS WireGuard split-tunnel handshake and ping."
