#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

small="$("$ROOT/scripts/estimate-cost.sh" 1 1 10 1)"
recommended="$("$ROOT/scripts/estimate-cost.sh" 2 4 20 1)"
large="$("$ROOT/scripts/estimate-cost.sh" 4 4 20 1)"

grep -q 'Estimated cost: 0.9250 TFT/hour' <<<"$small"
grep -q 'Estimated cost: 1.4500 TFT/hour' <<<"$recommended"
grep -q 'Estimated cost: 2.4500 TFT/hour' <<<"$large"

echo "PASS cost estimates"
