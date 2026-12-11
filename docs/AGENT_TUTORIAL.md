# Agent Tutorial

This tutorial takes a coding agent from an empty checkout to a verified ThreeFold VPS.

## Before starting

You need:

- A ThreeFold V3 account with a funded wallet.
- A healthy node with one free public IPv4.
- macOS or Linux.
- Git, SSH, curl, and Go 1.24 or newer.
- Permission to create and cancel ThreeFold contracts.

## Copy-paste agent prompt

```text
Read AGENTS.md and README.md. Use the configuration in .env. Estimate the hourly cost, deploy the ThreeFold VM, bootstrap Hello World and WireGuard, then prove HTTP, tunnel handshake, and internet egress. Never request my seed or password. Ask me to run tfcmd-login locally. Do not destroy anything unless I ask.
```

## Step 1: install tfcmd

The agent runs:

```bash
./scripts/install-tfcmd.sh
```

The installer:

1. Detects the operating system and CPU architecture.
2. Downloads the pinned tfcmd v0.6.1 asset.
3. Verifies its SHA-256 checksum.
4. Installs `tfcmd`, `tfcmd-login`, and `tfcmd-secure`.

## Step 2: authenticate safely

The agent must not receive the seed.

The user runs this in their own terminal:

```bash
tfcmd-login
```

The command stores the seed in the operating-system keychain. The agent can then run authenticated commands through `tfcmd-secure`.

The wrapper creates tfcmd's required plaintext configuration only for the duration of one command and deletes it on exit.

## Step 3: choose a node

Preview the public inventory:

```bash
curl -sS 'https://gridproxy.grid.tf/nodes?status=up&healthy=true&free_ips=1&size=1000'
```

Important fields:

- `nodeId`
- `country`
- `city`
- `healthy`
- `status`
- `farm_free_ips`
- `total_resources`
- `used_resources`
- `speed`
- `publicConfig`

A healthy node is not enough. The farm also needs a free public IPv4.

## Step 4: configure the VM

```bash
cp .env.example .env
```

Example:

```dotenv
TF_VM_NAME=tfvpntest
TF_NODE_ID=2007
TF_CPU=2
TF_MEMORY_GB=4
TF_ROOTFS_GB=20
TF_PUBLIC_IPV4=true
WG_PORT=443
```

Use an alphanumeric VM name because tfcmd requires one.

## Step 5: estimate cost

```bash
./scripts/estimate-cost.sh 2 4 20 1
```

The estimate uses ThreeFold's resource-unit formula and current policy values. It is an estimate, not a billing guarantee.

## Step 6: deploy

```bash
./scripts/deploy.sh
```

The script:

1. Creates a dedicated SSH key in `.state/`.
2. Runs tfcmd through the secure wrapper.
3. Requests one public IPv4.
4. Parses the assigned address.
5. Writes local state with mode `600`.

## Step 7: bootstrap

```bash
./scripts/bootstrap.sh
```

The bootstrap:

1. Builds a pinned `wireguard-go` binary.
2. Waits for SSH.
3. Uploads the website and bootstrap script.
4. Installs networking and WireGuard tools.
5. Configures two `zinit` services.
6. Starts HTTP on TCP 80.
7. Starts WireGuard on UDP 443.
8. Downloads client configs into `.state/`.

## Step 8: verify HTTP

```bash
./scripts/verify.sh
```

The check must find the page marker and both remote listeners.

## Step 9: verify the tunnel

```bash
sudo ./scripts/test-wireguard.sh
```

Required evidence:

- A latest WireGuard handshake.
- Five successful pings to `10.66.66.1`.
- Zero packet loss.

## Step 10: verify internet egress

```bash
sudo ./scripts/test-vpn-egress.sh
```

The probe routes only `1.1.1.1/32` through WireGuard. It must report the ThreeFold public IP.

This proves NAT and egress without replacing the operator's default route.

## Existing VPN conflict

If another VPN is active, nested UDP may not reach the ThreeFold endpoint.

On macOS, bypass the existing VPN for the endpoint:

```bash
sudo env WG_BYPASS_GATEWAY=192.168.0.1 ./scripts/test-vpn-egress.sh
```

Use the gateway of the physical network carrying the ThreeFold connection.

## Use the full tunnel

Import `.state/wg0full.conf` into the WireGuard app, or run:

```bash
sudo wg-quick up .state/wg0full.conf
sudo wg-quick down .state/wg0full.conf
```

The full configuration routes IPv4 and IPv6 through ThreeFold.

## Destroy the test

```bash
CONFIRM_DESTROY=tfvpntest ./scripts/destroy.sh
```

Verify cancellation:

```bash
tfcmd-secure get contracts
```

## What a good agent report contains

- Public Hello World URL.
- HTTP result.
- WireGuard handshake result.
- Egress IP result.
- Hourly TFT estimate.
- Current wallet balance and estimated runtime.
- Explicit statement that secrets stayed local.
- Cleanup command, without running it unless asked.
