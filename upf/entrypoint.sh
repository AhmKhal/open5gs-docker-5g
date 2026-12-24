#!/usr/bin/env bash
set -euo pipefail

# Create the ogstun TUN interface if it does not already exist
if ! ip link show ogstun >/dev/null 2>&1; then
    ip tuntap add name ogstun mode tun
fi

# Assign the UE gateway IPv4 address if not already assigned
if ! ip addr show dev ogstun | grep -q '10.46.0.1/16'; then
    ip addr add 10.46.0.1/16 dev ogstun
fi

# Bring ogstun up
ip link set ogstun up

# Enable IPv4 forwarding (may already be set via container sysctls)
sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true

# Configure NAT masquerading for UE traffic (idempotent)
iptables -t nat -C POSTROUTING -s 10.46.0.0/16 ! -o ogstun -j MASQUERADE 2>/dev/null \
    || iptables -t nat -A POSTROUTING -s 10.46.0.0/16 ! -o ogstun -j MASQUERADE

exec "$@"
