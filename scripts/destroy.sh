#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE="$ROOT/.state"
VM_ENV="$STATE/vm.env"
TF_CMD="${TF_CMD:-tfcmd-secure}"

[[ -f "$VM_ENV" ]] || { echo "Nothing to destroy." >&2; exit 1; }
set -a
# shellcheck source=/dev/null
source "$VM_ENV"
set +a

[[ "${CONFIRM_DESTROY:-}" == "$TF_VM_NAME" ]] || {
  echo "Set CONFIRM_DESTROY=$TF_VM_NAME to cancel this deployment." >&2
  exit 2
}

"$TF_CMD" cancel --project-name "$TF_PROJECT_NAME"

if [[ "${REMOVE_STATE:-0}" == "1" ]]; then
  rm -rf "$STATE"
  echo "Removed local deployment state."
fi

echo "Cancelled $TF_PROJECT_NAME."
