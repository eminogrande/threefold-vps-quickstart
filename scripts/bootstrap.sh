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

SSH_OPTS=(
  -i "$TF_SSH_KEY"
  -o IdentitiesOnly=yes
  -o StrictHostKeyChecking=accept-new
  -o ConnectTimeout=10
)

for attempt in $(seq 1 30); do
  if ssh "${SSH_OPTS[@]}" "root@$TF_VM_IP" true >/dev/null 2>&1; then
    break
  fi
  if [[ "$attempt" == "30" ]]; then
    echo "SSH did not become ready." >&2
    exit 1
  fi
  sleep 10
done

"$ROOT/scripts/build-wireguard-go.sh"

ssh "${SSH_OPTS[@]}" "root@$TF_VM_IP" 'rm -rf /tmp/threefold-site && mkdir -p /tmp/threefold-site'
scp -q "${SSH_OPTS[@]}" "$ROOT/site/index.html" "root@$TF_VM_IP:/tmp/threefold-site/index.html"
scp -q "${SSH_OPTS[@]}" "$ROOT/remote/bootstrap.sh" "root@$TF_VM_IP:/tmp/threefold-bootstrap.sh"
scp -q "${SSH_OPTS[@]}" "$STATE/wireguard-go-linux" "root@$TF_VM_IP:/tmp/wireguard-go"

# shellcheck disable=SC2029
ssh "${SSH_OPTS[@]}" "root@$TF_VM_IP" \
  "PUBLIC_IP='$TF_VM_IP' HTTP_PORT='${HTTP_PORT:-80}' WG_PORT='${WG_PORT:-443}' WG_SERVER_IP='${WG_SERVER_IP:-10.66.66.1/24}' WG_CLIENT_IP='${WG_CLIENT_IP:-10.66.66.2/32}' WG_CLIENT_DNS='${WG_CLIENT_DNS:-1.1.1.1}' bash /tmp/threefold-bootstrap.sh"

scp -q "${SSH_OPTS[@]}" \
  "root@$TF_VM_IP:/etc/wireguard/clients/full.conf" \
  "$STATE/wg0full.conf"
scp -q "${SSH_OPTS[@]}" \
  "root@$TF_VM_IP:/etc/wireguard/clients/split.conf" \
  "$STATE/wg0split.conf"
scp -q "${SSH_OPTS[@]}" \
  "root@$TF_VM_IP:/etc/wireguard/clients/probe.conf" \
  "$STATE/wg0probe.conf"
chmod 600 "$STATE/wg0full.conf" "$STATE/wg0split.conf" "$STATE/wg0probe.conf"

if command -v qrencode >/dev/null 2>&1; then
  qrencode -t png -o "$STATE/wg0full.png" < "$STATE/wg0full.conf"
  chmod 600 "$STATE/wg0full.png"
fi

echo "Bootstrap complete: http://$TF_VM_IP/"
echo "WireGuard client files are stored in .state with mode 600."
