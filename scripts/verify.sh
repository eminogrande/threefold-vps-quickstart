#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE="$ROOT/.state"
VM_ENV="$STATE/vm.env"

[[ -f "$VM_ENV" ]] || { echo "Run scripts/deploy.sh first." >&2; exit 1; }
set -a
# shellcheck source=/dev/null
[[ ! -f "$ROOT/.env" ]] || source "$ROOT/.env"
# shellcheck source=/dev/null
source "$VM_ENV"
set +a

HTTP_URL="http://$TF_VM_IP:${HTTP_PORT:-80}/"
HTTP_BODY="$(curl -fsS --max-time 20 "$HTTP_URL")"
grep -q "Hello, ThreeFold" <<<"$HTTP_BODY"

ssh -i "$TF_SSH_KEY" \
  -o IdentitiesOnly=yes \
  -o StrictHostKeyChecking=accept-new \
  -o ConnectTimeout=10 \
  "root@$TF_VM_IP" '
    set -e
    zinit status hello >/dev/null
    zinit status wireguard >/dev/null
    ss -lntp | grep ":${HTTP_PORT:-80} " >/dev/null
    ss -lunp | grep ":${WG_PORT:-443} " >/dev/null
  '

echo "PASS HTTP: $HTTP_URL"
echo "PASS remote services: hello and wireguard"
echo "WireGuard client test: sudo scripts/test-wireguard.sh"
