# Lessons from a Real ThreeFold Deployment

These lessons came from deploying and testing ThreeFold V3 full VMs in December 2026.

## 1. ThreeFold VMs use zinit

The Ubuntu 22.04 flist starts `/sbin/zinit init` as PID 1. `systemctl` exists but cannot connect to systemd.

Use `/etc/zinit/*.yaml` service definitions and `zinit` commands.

## 2. Minimal images lack normal Linux tools

The first relay failed with:

```text
configure relay: exec: "ip": executable file not found
```

The bootstrap installs `iproute2` and `iptables` before configuring networking.

## 3. WireGuard may need userspace mode

The ThreeFold kernel returned:

```text
Error: Unknown device type.
Unable to access interface: Protocol not supported
```

`wg-quick` can fall back to `wireguard-go`. The kit builds a pinned Linux binary locally and uploads it to the VM.

## 4. A healthy node can reject deployment

Some nodes returned module error 26, code 54:

```text
OnlyTwinAdminCanDeployOnThisNode
```

This is a node authorization restriction, not a wallet or resource problem. Choose another node.

## 5. Public IPv4 belongs to the farm

A node can be healthy while `farm_free_ips` is zero. Filter on both node health and farm IP availability.

## 6. Nearby geography does not guarantee a fast route

The tested South African node was reachable only through Mycelium. Its route used a European peer and produced 430–1,216 ms TCP connection times from Arusha.

The public IPv4 nodes in Belgium and the Netherlands measured roughly 236–260 ms QUIC RTT.

## 7. Mycelium addresses do not fit IPv4-only clients

Mycelium assigns IPv6 overlay addresses. The existing Speedbond client and relay used IPv4 UDP sockets, so a Mycelium-only node required additional protocol work.

## 8. tfcmd stores the mnemonic directly

Despite documentation describing encrypted storage, tfcmd v0.6.1 writes JSON containing the mnemonic to `.tfgridconfig`.

The secure wrapper avoids persistent plaintext by:

1. Reading seed chunks from the OS keychain.
2. Creating the required tfcmd file temporarily.
3. Restricting it to mode `600`.
4. Deleting it on exit.

## 9. macOS Keychain prompts truncate long values

Interactive `security add-generic-password -w` stored only 128 characters. The kit splits the seed into 96-character chunks and reconstructs it only while a command runs.

## 10. `--no-color` breaks tfcmd subcommands

This failed in tfcmd v0.6.1:

```bash
tfcmd --no-color deploy vm
```

Use:

```bash
tfcmd deploy vm
```

## 11. `grep -q` can fail under `pipefail`

An early-exiting `grep -q` can close the pipe before `ss` finishes writing. The producer then exits with SIGPIPE and the pipeline fails.

Use:

```bash
ss -lunp | grep ":443 " >/dev/null
```

## 12. Listener checks need retries

`zinit status` can report a service as running before the userspace WireGuard socket is ready. Wait up to 30 seconds for the actual listener.

## 13. The server needs an explicit client peer

Generating a client config is insufficient. The server's `wg0.conf` must contain the client's public key and `/32` allowed IP.

## 14. Nested VPNs can block the handshake

When Speedbond was active, the WireGuard endpoint was routed through another VPN and produced no handshake. A temporary host route through the physical gateway fixed it.

## 15. UDP 443 worked where UDP 51820 did not

The tested ThreeFold public network reached UDP 443 reliably. The kit defaults WireGuard to UDP 443.

## 16. Billing uses a TFT price floor

The chain stored an average TFT price of 2 mUSD but a minimum of 10 mUSD. Contract billing used the 10 mUSD floor.

## 17. Test deployments can be very short-lived

A 2 CPU, 4 GB, 20 GB VM with one public IPv4 was estimated at 1.45 TFT/hour. A 3.4658 TFT wallet therefore provided about 2 hours 23 minutes.

Always estimate runtime before deployment.

## 18. Running to zero locks the remaining funds

When the wallet could no longer cover billing:

- The VM became unreachable.
- The VM contract entered `GracePeriod`.
- The account showed almost no free TFT.
- Most remaining TFT appeared as reserved contract funds.
- tfcmd could not cancel because its minimum fee was 2 TFT.

Reserved contract funds are billed payments awaiting distribution to beneficiaries. They are not free balance and should not be expected to return.

Keep at least the current cancellation fee free, and destroy the deployment before the calculated runtime ends.
