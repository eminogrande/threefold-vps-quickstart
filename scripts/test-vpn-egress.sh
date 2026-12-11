#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${1:-$ROOT/.state/wg0probe.conf}"
PROBE_URL="${WG_PROBE_URL:-https://1.1.1.1/cdn-cgi/trace}"

[[ "$(id -u)" -eq 0 ]] || { echo "Run with sudo." >&2; exit 1; }
[[ -f "$CONFIG" ]] || { echo "WireGuard probe config not found." >&2; exit 1; }
command -v wg-quick >/dev/null 2>&1 || {
  echo "Install wireguard-tools first." >&2
  exit 1
}

endpoint="$(awk -F= '/^Endpoint/{gsub(/[[:space:]]/, "", $2); print $2; exit}' "$CONFIG")"
endpoint_ip="${endpoint%:*}"
route_added=0

cleanup() {
  wg-quick down "$CONFIG" >/dev/null 2>&1 || true
  if [[ "$route_added" == "1" ]]; then
    route -n delete -host "$endpoint_ip" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT INT TERM

if [[ -n "${WG_BYPASS_GATEWAY:-}" ]]; then
  route -n delete -host "$endpoint_ip" >/dev/null 2>&1 || true
  route -n add -host "$endpoint_ip" "$WG_BYPASS_GATEWAY"
  route_added=1
fi

wg-quick down "$CONFIG" >/dev/null 2>&1 || true
wg-quick up "$CONFIG"
sleep 3

trace="$(curl -fsS --max-time 30 "$PROBE_URL")"
grep -q '^ip=' <<<"$trace"
interface="$(wg show interfaces | awk '{print $NF}')"
[[ -n "$interface" ]] && wg show "$interface"

echo "PASS VPN egress through ThreeFold."
echo "$trace" | grep '^ip='
