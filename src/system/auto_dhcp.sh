#!/bin/sh
# Detect all wired network ports using ethtool. For every port that has
# a cable plugged in (Link detected: yes) run dhclient to obtain an IP.
# If no port has a cable connected, exit.
#
# ethtool queries the PHY directly, so an already-linked port is
# recognized immediately without waiting on the kernel carrier state.
# A short confirmation window (LINK_WAIT) only covers the case where a
# cable was just plugged in and the PHY is still auto-negotiating; ports
# with no cable are reported as soon as the window elapses, not per-port.

# Maximum seconds to wait for link auto-negotiation (shared across ports).
LINK_WAIT=8

found_link=0
ifaces=""

# Return 0 if ethtool reports a link on the given interface.
link_up() {
    ethtool "$1" 2>/dev/null | grep -q "Link detected: yes"
}

# Collect physical network interfaces and bring them up so the PHY can
# report link state. Bringing all up together lets negotiation run in
# parallel across ports.
for netpath in /sys/class/net/*; do
    iface=$(basename "$netpath")

    # Skip loopback and non-physical (virtual) interfaces.
    [ "$iface" = "lo" ] && continue
    [ -e "$netpath/device" ] || continue

    ifaces="$ifaces $iface"
    ip link set "$iface" up 2>/dev/null
done

if [ -z "$ifaces" ]; then
    echo "No physical network interfaces found. Exiting."
    exit 1
fi

# Poll all pending interfaces with ethtool. Any interface already linked
# is handled immediately; the shared window only accommodates PHYs still
# negotiating. Loop ends early once every interface has been resolved.
pending="$ifaces"
elapsed=0
while [ -n "$pending" ] && [ "$elapsed" -lt "$LINK_WAIT" ]; do
    still_pending=""
    for iface in $pending; do
        if link_up "$iface"; then
            echo "Cable detected on $iface, requesting IP via dhclient..."
            found_link=1
            dhclient -r "$iface" 2>/dev/null
            dhclient "$iface"
            ipaddr=$(ip -4 addr show "$iface" | awk '/inet /{print $2}')
            if [ -n "$ipaddr" ]; then
                echo "  $iface got IP: $ipaddr"
            else
                echo "  $iface: no IP obtained"
            fi
        else
            still_pending="$still_pending $iface"
        fi
    done
    pending=$still_pending
    [ -z "$pending" ] && break
    sleep 1
    elapsed=$((elapsed + 1))
done

# Report interfaces that never linked within the window.
for iface in $pending; do
    echo "No cable on $iface"
done

if [ "$found_link" -eq 0 ]; then
    echo "No network cable detected on any port. Exiting."
    exit 1
fi

echo "Done."
exit 0
