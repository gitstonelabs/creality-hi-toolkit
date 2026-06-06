#!/bin/sh
# gitStoneLabs: add CAN + extra USB-serial to the STOCK Creality Hi kernel (5.4.61).
# Out-of-tree modules built against the matching 5.4.61 BSP; vermagic matches stock
# and MODVERSIONS is off, so they insmod cleanly. NO kernel reflash. Run as root ON
# THE PRINTER, from the directory holding the .ko files.
VER=$(uname -r)
HERE=$(cd "$(dirname "$0")" && pwd)
DST="/lib/modules/$VER"
echo "kernel $VER  (modules are built for 5.4.61)"
[ "$VER" = "5.4.61" ] || echo "  ! WARNING: not 5.4.61 — insmod may reject (vermagic mismatch)"

# 1) install files + index so OpenWrt can modprobe them at boot
mkdir -p "$DST"
cp "$HERE"/*.ko "$DST"/ && echo "copied modules -> $DST"
depmod -a 2>/dev/null

# 2) load now, in dependency order (explicit; no reliance on depmod)
for m in can can-raw can-dev gs_usb slcan vcan cdc-acm cp210x ftdi_sio; do
  if insmod "$DST/$m.ko" 2>/dev/null; then echo "  + $m"; else echo "  . $m (already loaded / n/a)"; fi
done

# 3) persist across reboots (OpenWrt auto-loads /etc/modules.d/*)
printf 'can\ncan-raw\ncan-dev\ngs_usb\n' > /etc/modules.d/can
printf 'cdc-acm\ncp210x\nftdi_sio\n'     > /etc/modules.d/usb-serial-extra
echo "persistence -> /etc/modules.d/{can,usb-serial-extra}"

echo
echo "loaded:"; lsmod | grep -E 'can|gs_usb|cdc_acm|cp210x|ftdi_sio' || echo "  (none yet — plug a device to bind)"
echo
echo "verify:  USB-CAN -> 'ip link' shows can0  |  USB MCU -> /dev/ttyACM0  |  CP210x/FTDI -> /dev/ttyUSB0"
echo "bring CAN up:  ip link set can0 up type can bitrate 1000000   (BTT U2C default)"
echo "undo:  rm /etc/modules.d/can /etc/modules.d/usb-serial-extra; rmmod gs_usb can-dev can-raw can cdc-acm cp210x ftdi_sio"
