#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE="$ROOT/.state"
LOG="$STATE/deploy.log"
VM_ENV="$STATE/vm.env"

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck source=/dev/null
  source "$ROOT/.env"
  set +a
fi

TF_CMD="${TF_CMD:-tfcmd-secure}"
TF_VM_NAME="${TF_VM_NAME:-tfvpntest}"
TF_NODE_ID="${TF_NODE_ID:?Set TF_NODE_ID in .env}"
TF_CPU="${TF_CPU:-2}"
TF_MEMORY_GB="${TF_MEMORY_GB:-4}"
TF_ROOTFS_GB="${TF_ROOTFS_GB:-20}"
TF_SSH_KEY="${TF_SSH_KEY:-$STATE/id_ed25519}"

[[ "$TF_VM_NAME" =~ ^[A-Za-z0-9]+$ ]] || {
  echo "TF_VM_NAME must be alphanumeric." >&2
  exit 2
}

mkdir -p "$STATE"
chmod 700 "$STATE"

if [[ ! -f "$TF_SSH_KEY" ]]; then
  ssh-keygen -q -t ed25519 -N '' -f "$TF_SSH_KEY" -C "threefold-vps-kit"
fi
chmod 600 "$TF_SSH_KEY"
chmod 644 "$TF_SSH_KEY.pub"

args=(
  deploy vm
  --name "$TF_VM_NAME"
  --ssh "$TF_SSH_KEY.pub"
  --cpu "$TF_CPU"
  --memory "$TF_MEMORY_GB"
  --rootfs "$TF_ROOTFS_GB"
  --node "$TF_NODE_ID"
  --mycelium=false
  --ygg=false
)

if [[ "${TF_PUBLIC_IPV4:-true}" == "true" ]]; then
  args+=(--ipv4)
fi

if ! "$TF_CMD" "${args[@]}" >"$LOG" 2>&1; then
  sed -E 's/(token|mnemonic|seed)[^ ]*/\1=[redacted]/Ig' "$LOG" >&2
  exit 1
fi

vm_ip="$(sed -nE 's/.*vm ipv4: ([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+).*/\1/p' "$LOG" | tail -n 1)"
[[ -n "$vm_ip" ]] || {
  echo "Deployment succeeded but no public IPv4 was found." >&2
  echo "Inspect $LOG or enable TF_PUBLIC_IPV4." >&2
  exit 1
}

cat > "$VM_ENV" <<EOF
TF_VM_NAME=$TF_VM_NAME
TF_PROJECT_NAME=vm/$TF_VM_NAME
TF_NODE_ID=$TF_NODE_ID
TF_VM_IP=$vm_ip
TF_SSH_KEY=$TF_SSH_KEY
TF_CPU=$TF_CPU
TF_MEMORY_GB=$TF_MEMORY_GB
TF_ROOTFS_GB=$TF_ROOTFS_GB
EOF
chmod 600 "$VM_ENV"

echo "Deployed $TF_VM_NAME on node $TF_NODE_ID at $vm_ip."
echo "Next: scripts/bootstrap.sh"
