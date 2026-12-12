# Agent Playbook

Use this repository to deploy and verify a ThreeFold V3 VPS with a Hello World website and WireGuard VPN.

## Mission

Deliver one observable end-to-end result:

1. A ThreeFold full VM exists.
2. Its public IPv4 serves the Hello World page.
3. WireGuard completes a handshake.
4. Traffic can exit through the ThreeFold public IP.
5. No secret appears in Git or terminal output.

## Non-negotiable rules

- Never ask the user to paste a seed, password, private key, or token into chat.
- Ask the user to run `tfcmd-login` in their own terminal.
- Never print `.state/*.conf`, private keys, QR contents, or tfcmd credentials.
- Never commit `.env`, `.state/`, keys, or WireGuard configs.
- Show the estimated cost and runtime before creating a contract.
- Keep at least the current tfcmd cancellation fee in free TFT.
- Destroy the deployment before the calculated runtime ends.
- Use the node ID from `.env`; do not silently choose another node.
- Do not enable Mycelium or Yggdrasil for this public-IPv4 workflow.
- Do not destroy resources unless the user explicitly asks.
- Keep the deployment reversible with `scripts/destroy.sh`.
- Verify the real HTTP and VPN paths; process state alone is insufficient.

## Standard workflow

### 1. Inspect configuration

Read `.env` and confirm:

- `TF_NODE_ID`
- `TF_VM_NAME`
- `TF_CPU`
- `TF_MEMORY_GB`
- `TF_ROOTFS_GB`
- `TF_PUBLIC_IPV4=true`
- `WG_PORT`

Do not read or print the seed.

### 2. Confirm cost

Run:

```bash
./scripts/estimate-cost.sh "$TF_CPU" "$TF_MEMORY_GB" "$TF_ROOTFS_GB" 1
```

Report the hourly TFT estimate before deployment.

### 3. Confirm authentication

Run a harmless command:

```bash
tfcmd-secure get contracts
```

If it fails, ask the user to run:

```bash
tfcmd-login
```

Do not offer to receive the seed another way.

### 4. Deploy

Run:

```bash
./scripts/deploy.sh
```

Success requires a parsed public IPv4 in `.state/vm.env`.

### 5. Bootstrap

Run:

```bash
./scripts/bootstrap.sh
```

This installs packages, configures `zinit`, starts HTTP, and starts WireGuard.

### 6. Verify

Run:

```bash
./scripts/verify.sh
sudo ./scripts/test-wireguard.sh
sudo ./scripts/test-vpn-egress.sh
```

If another VPN intercepts UDP, set `WG_BYPASS_GATEWAY` to the physical LAN gateway.

## Required proof

Report only demonstrated results:

- HTTP status and page marker.
- Remote `zinit` service state.
- WireGuard latest handshake.
- Ping through `10.66.66.1`.
- Egress probe showing the ThreeFold public IP.

Do not claim full-tunnel operation from a split-tunnel ping alone.

## Known failures and fixes

### Wallet is nearly empty

The contract may enter `GracePeriod`, the VM may stop, and most funds may become reserved payments. tfcmd can also refuse cancellation when the free balance is below its minimum fee.

Do not wait for automatic cleanup. Stop and destroy the deployment before exhaustion.

### `OnlyTwinAdminCanDeployOnThisNode`

The node restricts deployments to its owner or renter. Choose another node in `.env`; do not retry unchanged.

### No public IPv4

The farm has no free public address. Choose a node whose farm has `farm_free_ips > 0`.

### `systemctl` cannot connect

ThreeFold images commonly use `zinit`. Use the supplied bootstrap; do not convert services to systemd.

### `ip: executable file not found`

The bootstrap installs `iproute2`. Do not replace ThreeFold networking manually.

### `Unknown device type` for WireGuard

The ThreeFold kernel lacks WireGuard. The bootstrap uploads a pinned `wireguard-go` userspace binary and lets `wg-quick` fall back to it.

### Bootstrap exits at the listener check

Wait for the listener instead of assuming startup is immediate. The supplied script retries for 30 seconds.

### Nested VPN produces no handshake

Route the ThreeFold endpoint through the physical gateway with `WG_BYPASS_GATEWAY`.

### `tfcmd` reports unknown command `vm`

Do not place `--no-color` before `deploy` in tfcmd v0.6.1.

### `grep -q` fails under `pipefail`

Read the full stream with `grep ... >/dev/null`; early `grep -q` can SIGPIPE the producer.

## Cleanup

Only when asked:

```bash
CONFIRM_DESTROY="$TF_VM_NAME" ./scripts/destroy.sh
```

Then confirm the project no longer appears in `tfcmd-secure get contracts`.

## Handoff format

Keep the final report short:

1. Live URL.
2. VPN proof.
3. Hourly cost and remaining runtime.
4. Files changed.
5. Remaining risk or cleanup action.
