# Cost Model

ThreeFold bills node contracts from storage, compute, and public-IP units.

## Formula

The kit uses the default pricing policy values found in tfchain:

| Resource | Policy value |
|---|---:|
| Storage unit | 50,000 |
| Compute unit | 100,000 |
| Public IPv4 | 40,000 |

Storage units:

```text
SU = disk_gb / 200
```

Compute units:

```text
CU1 = max(memory_gb / 4, cpu / 2)
CU2 = max(memory_gb / 8, cpu)
CU3 = max(memory_gb / 2, cpu / 4)
CU = min(CU1, CU2, CU3)
```

Hourly units:

```text
units = SU × 50,000 + CU × 100,000 + public_ips × 40,000
```

TFT conversion:

```text
TFT/hour = units / (TFT_price_musd × 10,000)
```

The chain can enforce a minimum TFT price. During the test, billing used 10 mUSD even though the average price was lower.

## Examples

| CPU | Memory | Disk | Public IPv4 | Estimated TFT/hour |
|---:|---:|---:|---:|---:|
| 1 | 1 GB | 10 GB | 1 | 0.925 |
| 2 | 2 GB | 20 GB | 1 | 1.450 |
| 2 | 4 GB | 20 GB | 1 | 1.450 |
| 4 | 4 GB | 20 GB | 1 | 2.450 |

Run the calculator:

```bash
./scripts/estimate-cost.sh 2 4 20 1
```

## Runtime estimate

```text
runtime_hours = wallet_TFT / estimated_TFT_per_hour
```

Example:

```text
3.4658 TFT / 1.45 TFT/hour = 2.39 hours
```

That is approximately 2 hours 23 minutes.

## Important limits

- Pricing policy values can change.
- The TFT price floor can change.
- Certified nodes can cost 25% more.
- Existing contracts can consume the same wallet.
- Network-resource reports can add charges.
- Billing is calculated on chain, not by this repository.

Treat the script as an estimate and verify current chain state before deployment.
