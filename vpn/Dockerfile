FROM alpine:3.20
RUN apk add --no-cache openvpn iptables ip6tables iproute2
COPY entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
