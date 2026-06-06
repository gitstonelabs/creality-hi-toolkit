#!/bin/sh
# disable-creality-extras.sh [disable|enable]   (default: disable)
#
# Turn off the non-essential Creality services that waste CPU and spam the log, without
# touching the print stack (klipper, klipper_mcu, moonraker, nginx) or the touchscreen UI
# (app / master-server). Fully reversible: run again with 'enable' to restore.
#
# Run as root ON THE PRINTER with it reachable, then confirm the screen, Fluidd, and a print
# still work.

ACTION="${1:-disable}"

# Clear wins, safe to disable:
#   play  - boot sound/animation, the number-one log spammer (cedarc "Invalid plugin")
#   adbd  - Android ADB over USB; unused if you use SSH
#   mdns  - advertises _Creality-<serial> on the LAN; you connect by IP anyway
SAFE="play adbd mdns"

# OPTIONAL - the camera. webrtc/cam_app encode 720p continuously and cost real CPU.
# Uncomment the next line only if you do NOT use the printer's camera.
OPTIONAL=""
# OPTIONAL="webrtc"

echo "== ${ACTION} Creality extras =="
for s in $SAFE $OPTIONAL; do
    if [ -x "/etc/init.d/$s" ]; then
        "/etc/init.d/$s" "$ACTION" 2>/dev/null
        if [ "$ACTION" = "disable" ]; then
            "/etc/init.d/$s" stop 2>/dev/null
        else
            "/etc/init.d/$s" start 2>/dev/null
        fi
        echo "  $ACTION $s"
    else
        echo "  (skip $s - not present)"
    fi
done

echo
echo "== clock / NTP note =="
echo "If you also run the privacy lockdown, ntpd's off-LAN servers are blocked and the clock"
echo "will not sync. If your router serves NTP, point the printer at it (it auto-detects your"
echo "gateway here):"
GW=$(ip route show default 2>/dev/null | awk '/default/{print $3; exit}')
if [ -n "$GW" ]; then
    echo "   uci set system.ntp.server='$GW'; uci commit system; /etc/init.d/sysntpd restart"
else
    echo "   uci set system.ntp.server='<your-router-ip>'; uci commit system; /etc/init.d/sysntpd restart"
fi
echo "Or set it once by hand:  date -s \"YYYY-MM-DD HH:MM:SS\""

echo
echo "Done ($ACTION). Reverse with:  sh $0 enable"
