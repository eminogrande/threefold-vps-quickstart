#!/usr/bin/env bash
set -euo pipefail

CPU="${1:-2}"
MEMORY_GB="${2:-4}"
DISK_GB="${3:-20}"
PUBLIC_IPS="${4:-1}"

# ThreeFold default pricing policy values from tfchain.
SU_PRICE=50000
CU_PRICE=100000
IPU_PRICE=40000
TFT_PRICE_MUSD="${TFT_PRICE_MUSD:-10}"

max() { awk -v a="$1" -v b="$2" 'BEGIN { print (a > b) ? a : b }'; }
min() { awk -v a="$1" -v b="$2" 'BEGIN { print (a < b) ? a : b }'; }

su="$(awk -v disk="$DISK_GB" 'BEGIN { print disk / 200 }')"
cu_1="$(max "$(awk -v m="$MEMORY_GB" 'BEGIN { print m / 4 }')" "$(awk -v c="$CPU" 'BEGIN { print c / 2 }')")"
cu_2="$(max "$(awk -v m="$MEMORY_GB" 'BEGIN { print m / 8 }')" "$CPU")"
cu_3="$(max "$(awk -v m="$MEMORY_GB" 'BEGIN { print m / 2 }')" "$(awk -v c="$CPU" 'BEGIN { print c / 4 }')")"
cu="$(min "$(min "$cu_1" "$cu_2")" "$cu_3")"

hourly_units="$(awk -v su="$su" -v cu="$cu" -v ips="$PUBLIC_IPS" \
  -v su_price="$SU_PRICE" -v cu_price="$CU_PRICE" -v ipu_price="$IPU_PRICE" \
  'BEGIN { print su * su_price + cu * cu_price + ips * ipu_price }')"

tft_per_hour="$(awk -v units="$hourly_units" -v price="$TFT_PRICE_MUSD" \
  'BEGIN { printf "%.4f", units / (price * 10000) }')"

printf 'CPU: %s\n' "$CPU"
printf 'Memory: %s GB\n' "$MEMORY_GB"
printf 'Disk: %s GB\n' "$DISK_GB"
printf 'Public IPv4: %s\n' "$PUBLIC_IPS"
printf 'Storage units: %s\n' "$su"
printf 'Compute units: %s\n' "$cu"
printf 'Estimated cost: %s TFT/hour\n' "$tft_per_hour"
