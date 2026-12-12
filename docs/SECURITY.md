# Security Notes

This repository is a test kit. Production use requires additional hardening.

## Protected assets

- ThreeFold seed and wallet funds.
- SSH private key.
- WireGuard server and client private keys.
- Public VPS access.
- Account and contract state.

## Seed handling

Never put a seed in:

- Chat messages.
- Shell history.
- Command-line arguments.
- Environment variables.
- Git commits.
- Logs or screenshots.

Use `tfcmd-login`. It stores chunks in the operating-system keychain.

`tfcmd-secure` creates tfcmd's required plaintext file only while a command runs and removes it on exit.

## Why tfcmd-login exists

Official tfcmd v0.6.1 writes the mnemonic directly to `.tfgridconfig`. Its source does not encrypt the value.

The wrapper reduces persistent exposure but does not make the wallet immune to a compromised user account.

## SSH

The deployment creates a dedicated Ed25519 key in `.state/`.

- The private key uses mode `600`.
- The key has no passphrase because unattended bootstrap needs it.
- `.state/` is gitignored.
- Destroying the deployment should be followed by deleting local state.

For production, use a hardware-backed key or a passphrase-protected key with an agent.

## WireGuard

The bootstrap generates:

- One server keypair.
- One client keypair.
- Full-tunnel client config.
- Split-tunnel client config.
- Egress-probe client config.

Client configs remain in `.state/` with mode `600`.

The server uses NAT and IP forwarding. It does not implement:

- Multiple-client management.
- Key rotation.
- Revocation.
- Automated client provisioning.
- DNS filtering.
- Traffic logging policy.

## Network exposure

The test exposes:

- TCP 22 for SSH.
- TCP 80 for Hello World.
- UDP 443 for WireGuard.

No strict inbound firewall policy is applied. Add one before production use.

## HTTP

The Hello World site uses Python's built-in HTTP server.

It is suitable only for a deployment proof. Replace it with a maintained web server and TLS for production.

## Credentials exposed during testing

Any seed or password pasted into chat must be considered compromised. Rotate it after testing.

The repository intentionally contains no real seed, password, private key, token, or WireGuard config.

## Deployment authorization

Creating a ThreeFold contract spends funds. Agents must show the estimate first and must not deploy on a different node silently.

Cancellation is supported through `scripts/destroy.sh`, but agents must not run it without explicit approval.

## Wallet exhaustion

Do not rely on automatic contract cleanup.

An underfunded contract can enter `GracePeriod`, stop the VM, and reserve billed funds for distribution. Those reserved funds are not free balance.

tfcmd can also require a minimum free balance for cancellation. Keep enough free TFT for the current cancellation fee and destroy the deployment before its estimated runtime ends.
