#!/bin/sh
# Kill switch: only tunnel traffic and the VPN handshake itself may leave the container.
set -e
CONF=/vpn/client.ovpn
HOST=$(awk '$1=="remote"{print $2; exit}' $CONF)   # shortcut: must be an IP, a hostname can't resolve once DNS is blocked
PORT=$(awk '$1=="remote"{print $3; exit}' $CONF)
PROTO=$(awk '$1=="proto"{print $2; exit}' $CONF | sed 's/[46]$//; s/-.*//')
for ipt in iptables ip6tables; do
    $ipt -F; $ipt -P INPUT DROP; $ipt -P FORWARD DROP; $ipt -P OUTPUT DROP
    $ipt -A INPUT -i lo -j ACCEPT
    $ipt -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
    $ipt -A OUTPUT -o lo -j ACCEPT
    $ipt -A OUTPUT -o tun+ -j ACCEPT
    $ipt -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
done
iptables -A INPUT -i eth0 -p tcp -m multiport --dports 8317,8080,54545,1455,8085,51121 -j ACCEPT   # API, keeper (reached by caddy) + OAuth login callbacks
iptables -A OUTPUT -o eth0 -p "${PROTO:-udp}" -d "$HOST" --dport "${PORT:-1194}" -j ACCEPT
exec openvpn --config $CONF
