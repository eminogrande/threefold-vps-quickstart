#!/usr/bin/env bash
set -euo pipefail
umask 077
trap 'echo "Bootstrap failed at line $LINENO." >&2' ERR

HTTP_PORT="${HTTP_PORT:-80}"
WG_PORT="${WG_PORT:-443}"
WG_SERVER_IP="${WG_SERVER_IP:-10.66.66.1/24}"
WG_CLIENT_IP="${WG_CLIENT_IP:-10.66.66.2/32}"
WG_CLIENT_DNS="${WG_CLIENT_DNS:-1.1.1.1}"
PUBLIC_IP="${PUBLIC_IP:?PUBLIC_IP is required}"

[[ "$(id -u)" -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
command -v zinit >/dev/null 2>&1 || {
  echo "This bootstrap expects the ThreeFold zinit image." >&2
  exit 1
}

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq iproute2 iptables python3 wireguard-tools >/tmp/threefold-apt.log 2>&1

install -d -m 755 /srv/hello
install -m 644 /tmp/threefold-site/index.html /srv/hello/index.html
install -m 755 /tmp/wireguard-go /usr/local/sbin/wireguard-go

cat > /etc/zinit/hello.yaml <<YAML
exec: /usr/bin/python3 -m http.server ${HTTP_PORT} --bind 0.0.0.0 --directory /srv/hello
log: stdout
YAML

install -d -m 700 /etc/wireguard/clients
server_private="/etc/wireguard/server-private.key"
server_public="/etc/wireguard/server-public.key"
client_private="/etc/wireguard/client-private.key"
client_public="/etc/wireguard/client-public.key"

[[ -f "$server_private" ]] || wg genkey > "$server_private"
[[ -f "$server_public" ]] || wg pubkey < "$server_private" > "$server_public"
[[ -f "$client_private" ]] || wg genkey > "$client_private"
[[ -f "$client_public" ]] || wg pubkey < "$client_private" > "$client_public"
chmod 600 "$server_private" "$client_private"

default_interface="$(ip -4 route show default | awk '{print $5; exit}')"
[[ -n "$default_interface" ]] || {
  echo "Could not detect the public network interface." >&2
  exit 1
}

cat > /etc/wireguard/wg0.conf <<EOF
[Interface]
Address = ${WG_SERVER_IP}
ListenPort = ${WG_PORT}
PrivateKey = $(cat "$server_private")
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -A FORWARD -o wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o ${default_interface} -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o ${default_interface} -j MASQUERADE

[Peer]
PublicKey = $(cat "$client_public")
AllowedIPs = ${WG_CLIENT_IP}
EOF
chmod 600 /etc/wireguard/wg0.conf

cat > /etc/wireguard/clients/full.conf <<EOF
[Interface]
PrivateKey = $(cat "$client_private")
Address = ${WG_CLIENT_IP}
DNS = ${WG_CLIENT_DNS}

[Peer]
PublicKey = $(cat "$server_public")
Endpoint = ${PUBLIC_IP}:${WG_PORT}
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
EOF

cat > /etc/wireguard/clients/split.conf <<EOF
[Interface]
PrivateKey = $(cat "$client_private")
Address = ${WG_CLIENT_IP}

[Peer]
PublicKey = $(cat "$server_public")
Endpoint = ${PUBLIC_IP}:${WG_PORT}
AllowedIPs = 10.66.66.0/24
PersistentKeepalive = 25
EOF
cat > /etc/wireguard/clients/probe.conf <<EOF
[Interface]
PrivateKey = $(cat "$client_private")
Address = ${WG_CLIENT_IP}

[Peer]
PublicKey = $(cat "$server_public")
Endpoint = ${PUBLIC_IP}:${WG_PORT}
AllowedIPs = 1.1.1.1/32
PersistentKeepalive = 25
EOF
chmod 600 /etc/wireguard/clients/full.conf /etc/wireguard/clients/split.conf /etc/wireguard/clients/probe.conf

cat > /usr/local/sbin/threefold-wireguard <<'SERVICE'
#!/usr/bin/env bash
set -euo pipefail

cleanup() {
  wg-quick down wg0 >/dev/null 2>&1 || true
}
trap cleanup EXIT

export WG_QUICK_USERSPACE_IMPLEMENTATION=/usr/local/sbin/wireguard-go
wg-quick up wg0
sleep infinity &
child=$!
trap 'kill "$child" 2>/dev/null || true; cleanup; exit 0' TERM INT
wait "$child"
SERVICE
chmod 700 /usr/local/sbin/threefold-wireguard

cat > /etc/zinit/wireguard.yaml <<'YAML'
exec: /usr/local/sbin/threefold-wireguard
log: stdout
YAML

cat > /etc/sysctl.d/99-threefold-vpn.conf <<'SYSCTL'
net.ipv4.ip_forward = 1
SYSCTL
sysctl --system >/dev/null 2>&1 || true

start_zinit_service() {
  local service="$1"
  zinit stop "$service" >/dev/null 2>&1 || true
  zinit forget "$service" >/dev/null 2>&1 || true
  timeout 5 zinit monitor "$service" >/dev/null 2>&1 || true
  zinit start "$service" >/dev/null 2>&1 || true
  sleep 2
  zinit status "$service" >/dev/null
}

start_zinit_service hello
start_zinit_service wireguard

wait_for_listener() {
  local protocol="$1"
  local port="$2"
  local _
  for _ in $(seq 1 30); do
    if [[ "$protocol" == "tcp" ]]; then
      ss -lntp | grep ":${port} " >/dev/null && return 0
    else
      ss -lunp | grep ":${port} " >/dev/null && return 0
    fi
    sleep 1
  done
  return 1
}

wait_for_listener tcp "$HTTP_PORT"
wait_for_listener udp "$WG_PORT"

echo "Hello World: http://${PUBLIC_IP}:${HTTP_PORT}/"
echo "WireGuard: UDP ${WG_PORT}"
