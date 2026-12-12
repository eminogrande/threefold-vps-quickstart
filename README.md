# ThreeFold VPS Kit

Deploy a real ThreeFold V3 virtual machine, publish a Hello World page, and run a working WireGuard VPN in minutes.

This repository is designed for both humans and coding agents. It turns the undocumented parts of ThreeFold into one repeatable path:

```text
ThreeFold seed → tfcmd → public IPv4 VM → zinit → Hello World + WireGuard
```

## What you get

- A pinned, checksum-verified `tfcmd` installer.
- Secure seed storage in the operating-system keychain.
- One-command VM deployment.
- A static website managed by ThreeFold's `zinit`.
- A WireGuard server with full-tunnel, split-tunnel, and egress-probe clients.
- A userspace WireGuard fallback for ThreeFold kernels without the module.
- Cost estimation, verification, and safe destruction scripts.
- An agent playbook with proven failure fixes.

## Quick start

### 1. Install the pinned CLI

```bash
./scripts/install-tfcmd.sh
```

The installer verifies the release checksum before installing.

### 2. Store your seed locally

```bash
tfcmd-login
```

Enter the seed only in this terminal prompt. The kit stores it in macOS Keychain or Linux Secret Service. It never writes the seed into the repository.

### 3. Configure the deployment

```bash
cp .env.example .env
```

Set at least:

```dotenv
TF_NODE_ID=2007
TF_VM_NAME=tfvpntest
TF_CPU=2
TF_MEMORY_GB=4
TF_ROOTFS_GB=20
TF_PUBLIC_IPV4=true
```

Node inventory changes. Confirm the node is healthy, rentable for deployments, and has a free public IPv4.

### 4. Estimate cost

```bash
./scripts/estimate-cost.sh 2 4 20 1
```

The default example is approximately `1.45 TFT/hour` under the current pricing policy and minimum TFT price.

Do not run the wallet to zero. ThreeFold moves underfunded contracts into a grace period, reserves billed funds for distribution, and may leave too little free TFT for tfcmd's cancellation fee. Destroy the VM before its estimated runtime ends.

### 5. Deploy and bootstrap

```bash
./scripts/deploy.sh
./scripts/bootstrap.sh
./scripts/verify.sh
```

The public Hello World URL is printed after bootstrap.

### 6. Prove the VPN works

```bash
sudo ./scripts/test-wireguard.sh
sudo ./scripts/test-vpn-egress.sh
```

The first test proves the encrypted tunnel and server ping. The second proves internet egress through the ThreeFold public IP.

If another VPN is already active, bypass it for the ThreeFold endpoint:

```bash
sudo env WG_BYPASS_GATEWAY=YOUR_LAN_GATEWAY ./scripts/test-vpn-egress.sh
```

### 7. Destroy the test

```bash
CONFIRM_DESTROY=tfvpntest ./scripts/destroy.sh
```

Add `REMOVE_STATE=1` to remove local deployment state after cancellation.

## Agent quick start

Give your coding agent this prompt:

```text
Read AGENTS.md. Deploy the ThreeFold VM configured in .env, bootstrap Hello World and WireGuard, then verify HTTP, tunnel handshake, and VPN egress. Never ask for my seed or password. Ask me to run tfcmd-login locally. Show the estimated cost before deployment. Do not destroy anything unless asked.
```

The complete walkthrough is in [docs/AGENT_TUTORIAL.md](docs/AGENT_TUTORIAL.md).

## Live test proof

The successful deployment, HTTP response, WireGuard handshake, tunnel ping, egress IP, and later grace-period state are recorded in [docs/PROOF.md](docs/PROOF.md).

Sanitized raw excerpts are available in [docs/proof/live-test-excerpt.txt](docs/proof/live-test-excerpt.txt).

## Architecture

```text
Operator
  │
  ├── tfcmd-secure
  │     └── temporary tfcmd config from OS keychain
  │
  ├── ThreeFold V3 contract
  │     └── Ubuntu 22.04 full VM + public IPv4
  │
  └── zinit
        ├── sshd
        ├── Python Hello World on TCP 80
        └── WireGuard on UDP 443
              ├── wg-quick
              └── wireguard-go userspace fallback
```

## Important ThreeFold differences

- ThreeFold full VMs commonly use `zinit`, not `systemd`.
- Minimal images may not include `ip`, `iptables`, or the WireGuard kernel module.
- A node can be healthy but reject deployment with `OnlyTwinAdminCanDeployOnThisNode`.
- Public IPv4 availability is separate from node health.
- Official `tfcmd` stores its mnemonic in plaintext when used directly.
- Mycelium-only addresses are IPv6; this kit uses public IPv4 for standard WireGuard clients.
- `--no-color` before a `tfcmd` subcommand breaks command parsing in v0.6.1.

See [docs/LESSONS.md](docs/LESSONS.md) for the complete list.

## Security scope

This is a test kit, not a hardened production VPN.

- No inbound firewall policy is enforced.
- The Hello World server is plain HTTP.
- One WireGuard client is generated.
- Client private keys remain in `.state/` with mode `600`.
- `.state/`, `.env`, keys, and WireGuard configs are gitignored.
- Rotate any seed or password that appears in chat, logs, or screenshots.

Read [docs/SECURITY.md](docs/SECURITY.md) before adapting it for production.

## Repository map

| Path | Purpose |
|---|---|
| `AGENTS.md` | Rules and workflow for coding agents |
| `bin/tfcmd-login` | Stores the seed in the OS keychain |
| `bin/tfcmd-secure` | Runs tfcmd without persistent plaintext seed storage |
| `scripts/deploy.sh` | Creates the ThreeFold VM |
| `scripts/bootstrap.sh` | Uploads and starts the services |
| `remote/bootstrap.sh` | Configures the ThreeFold VM |
| `scripts/verify.sh` | Checks HTTP and remote listeners |
| `scripts/test-wireguard.sh` | Proves handshake and tunnel ping |
| `scripts/test-vpn-egress.sh` | Proves internet egress through ThreeFold |
| `scripts/destroy.sh` | Cancels the ThreeFold project |
| `docs/` | Tutorial, lessons, security, cost, and benchmark notes |

## License

MIT
