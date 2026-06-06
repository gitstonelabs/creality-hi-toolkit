#!/bin/sh
# install-lan-lockdown.sh - install the lan-lockdown egress block and make it persist.
#
# Installs /usr/bin/lan-lockdown, an ifup hotplug hook, and an rc.local hook, so the block
# re-applies on every boot and every network restart while the flag file exists. Installing
# does NOT turn the block on; you do that with `lan-lockdown on`.
#
# Run as root ON THE PRINTER, from the directory holding the lan-lockdown script.

set -e
HERE=$(cd "$(dirname "$0")" && pwd)

[ -f "$HERE/lan-lockdown" ] || { echo "ABORT: lan-lockdown not found next to this script"; exit 1; }
install -m 0755 "$HERE/lan-lockdown" /usr/bin/lan-lockdown
echo "installed /usr/bin/lan-lockdown"

# re-apply on interface up (covers boot and every network restart) while the flag is set
mkdir -p /etc/hotplug.d/iface
cat > /etc/hotplug.d/iface/99-lan-lockdown <<'EOF'
#!/bin/sh
[ "$ACTION" = ifup ] || exit 0
[ -f /etc/lan-lockdown.on ] || exit 0
/usr/bin/lan-lockdown on >/dev/null 2>&1
EOF
chmod +x /etc/hotplug.d/iface/99-lan-lockdown
echo "installed /etc/hotplug.d/iface/99-lan-lockdown"

# belt and suspenders: also re-apply from rc.local at boot
if [ -f /etc/rc.local ] && ! grep -q lan-lockdown /etc/rc.local; then
    sed -i 's#^exit 0#[ -f /etc/lan-lockdown.on ] \&\& /usr/bin/lan-lockdown on\nexit 0#' /etc/rc.local 2>/dev/null || true
    echo "hooked /etc/rc.local"
fi

echo
echo "Installed. The block is not on yet."
echo "  turn ON :  lan-lockdown on        (re-applies on every boot from now on)"
echo "  status  :  lan-lockdown status"
echo "  turn OFF:  lan-lockdown off        (needed before opkg/pip reach the internet)"
echo
echo "Reminder: NTP is off-LAN, so the clock will not sync while the lockdown is on."
echo "If your router serves NTP, point the printer at it, otherwise set the clock by hand."
