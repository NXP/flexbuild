#!/bin/sh
# gen-resolv-conf.sh - build /etc/resolv.conf from systemd-networkd DHCP leases.
#
# This image runs systemd-networkd for DHCP but intentionally does NOT ship
# systemd-resolved. Without resolved nothing writes /etc/resolv.conf, so the
# DNS servers handed out by DHCP (stored by networkd in its per-link lease
# files) never reach the resolver library. This helper reads those lease files
# and regenerates /etc/resolv.conf so name resolution follows the DNS of the
# network the board is actually attached to.
#
# It is driven by gen-resolv-conf.path (watches the lease directory) and by
# gen-resolv-conf.service (After=systemd-networkd.service), so it runs on every
# DHCP lease/renew without any interactive step.
#
# networkd lease files live under /run/systemd/netif/leases/<ifindex> and carry
# lines of the form:
#     DNS=165.114.89.4 134.27.184.40
#     DOMAINNAME=example.net
# The leading "# This is private data. Do not parse." banner refers to the
# ABI stability of the format; the key=value lines have been stable for years
# and there is no public API to query them without systemd-resolved, so parsing
# the DNS/DOMAINNAME keys is the pragmatic choice for a resolved-less image.

LEASE_DIR=/run/systemd/netif/leases
OUT=/etc/resolv.conf
TMP="${OUT}.tmp.$$"

dns=""
domain=""

if [ -d "$LEASE_DIR" ]; then
    for f in "$LEASE_DIR"/*; do
        [ -f "$f" ] || continue
        d=$(sed -n 's/^DNS=//p' "$f")
        [ -n "$d" ] && dns="$dns $d"
        dm=$(sed -n 's/^DOMAINNAME=//p' "$f")
        [ -z "$domain" ] && [ -n "$dm" ] && domain="$dm"
    done
fi

# Nothing learned yet (e.g. link still negotiating). Leave any existing file
# untouched so we do not clobber a good resolv.conf with an empty one.
if [ -z "$dns" ]; then
    exit 0
fi

{
    echo "# Generated from systemd-networkd DHCP lease by gen-resolv-conf."
    echo "# Do not edit; regenerated on every DHCP lease."
    [ -n "$domain" ] && echo "search $domain"
    for ns in $dns; do
        echo "nameserver $ns"
    done
} > "$TMP"

chmod 644 "$TMP"
mv -f "$TMP" "$OUT"
