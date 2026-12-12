# Live Deployment Proof

This document records the successful end-to-end ThreeFold test and its later wallet exhaustion.

The server is no longer live. The evidence below was captured while the deployment was running.

## What was deployed

| Item | Value |
|---|---|
| ThreeFold network | Mainnet |
| Node | 2007 |
| Location | Belgium |
| VM size | 2 CPU, 4 GB memory, 20 GB disk |
| Public IPv4 | 185.69.167.183 |
| HTTP | TCP 80 |
| WireGuard | UDP 443 |
| VM contract | 2121118 |
| Network contract | 2121117 |

## Proof 1: ThreeFold deployment

The deployment command returned:

```text
Deployed tfvpntest on node 2007 at 185.69.167.183.
```

The saved local state recorded the requested 2 CPU, 4 GB memory, and 20 GB root disk.

## Proof 2: public Hello World

The public endpoint returned:

```text
HTTP/1.0 200 OK
Server: SimpleHTTP/0.6 Python/3.10.12
Content-type: text/html
Content-Length: 943
```

The verification script also found the `Hello, ThreeFold` page marker and both remote listeners.

## Proof 3: WireGuard handshake

The split-tunnel test completed a real WireGuard handshake:

```text
latest handshake: 8 seconds ago
transfer: 732 B received, 820 B sent
```

Five tunnel pings succeeded:

```text
5 packets transmitted, 5 packets received, 0.0% packet loss
round-trip min/avg/max/stddev = 371.627/449.884/492.122/43.053 ms
```

## Proof 4: internet egress

The egress probe routed `1.1.1.1/32` through WireGuard and returned:

```text
PASS VPN egress through ThreeFold.
ip=185.69.167.183
```

This proves the tunnel, server forwarding, NAT, and public exit address worked together.

## What happened later

The wallet ran out during the test.

Current chain state:

```text
VM contract 2121118: GracePeriod
Free balance: 0.00005 TFT
Reserved balance: 3.4637228 TFT
```

HTTP and SSH later became unreachable.

The reserved TFT represents billed contract funds awaiting distribution to the node and foundation beneficiaries. It is not free balance and is not a pending refund.

The VM contract remained in `GracePeriod` at the time of capture. The zero-resource network contract remained `Created`.

## Reproduction

Run:

```bash
./scripts/deploy.sh
./scripts/bootstrap.sh
./scripts/verify.sh
sudo ./scripts/test-wireguard.sh
sudo ./scripts/test-vpn-egress.sh
```

Destroy before the wallet reaches its cancellation-fee minimum:

```bash
CONFIRM_DESTROY=tfvpntest ./scripts/destroy.sh
```

## Raw evidence

The sanitized session excerpts are stored in:

```text
docs/proof/live-test-excerpt.txt
```

SHA-256:

```text
3cc8efde9a5be9b15db90b6425501319585e6a7cef484c1a9d4878397887bea9
```

The excerpt excludes seed, password, private keys, tokens, and WireGuard client configuration.
