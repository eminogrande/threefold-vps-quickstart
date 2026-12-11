# Benchmark: Arusha to ThreeFold

Measured on 11 December 2026 from Arusha, Tanzania.

The goal was to find a fast ThreeFold VPS for a VPN relay. Results are point-in-time measurements and will change with inventory and routing.

## Public IPv4 candidates

| Location | Node | QUIC RTT |
|---|---:|---:|
| Belgium | 2007 | about 243 ms |
| Netherlands | 8009 | about 236–260 ms |

The existing Germany relay measured about 186–193 ms during the same period.

## Mycelium-only candidate

A South African VM on node 3882 was reachable through Mycelium.

- TCP connection times ranged from 430 to 1,216 ms.
- The selected route used a European Mycelium peer.
- The route was unstable.
- The VM had no public IPv4.

## Public-node throughput

Using four TCP streams over one Tanzanian mobile link:

| Node | Download | Upload received |
|---|---:|---:|
| 8009 | about 28 Mbps | about 3 Mbps |
| 2007 | about 28 Mbps | about 2 Mbps |

These values were limited by the Tanzanian link and high round-trip time, not the node's advertised capacity.

## Final test deployment

The live kit deployment used:

- Node 2007 in Belgium.
- 2 CPU.
- 4 GB memory.
- 20 GB root disk.
- One public IPv4.
- HTTP on TCP 80.
- WireGuard on UDP 443.

Verified results:

- HTTP returned 200 and the page marker.
- WireGuard completed a handshake.
- Five tunnel pings succeeded with zero loss.
- The egress probe reported the ThreeFold public IP.

## Interpretation

Node 2007 was the best tested ThreeFold candidate for this workflow because it had:

- A free public IPv4.
- High measured node bandwidth.
- Enough free CPU and memory.
- Lower observed cost than the certified Netherlands node.

It was still slower than the existing Germany relay in latency tests. The kit proves functionality and reproducibility; it does not claim the fastest route.
