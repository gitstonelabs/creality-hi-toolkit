# Research: Stock Firmware Analysis

This document describes what was found during analysis of the Creality Hi stock
firmware that motivated the toolkit in this repository. It covers the kernel driver
inventory, what Creality compiled out, the cloud services running on the printer
by default, and what this means for users who want to use their hardware without
Creality's supervision.

## The stock OS

The Creality Hi ships on an Allwinner T113-S3 (sun8iw20p1) SoC running a Creality
build of OpenWrt 21.02 based on Linux kernel 5.4.61. The build uses the Allwinner
vendor BSP as its kernel source. It is not a mainline kernel build. It was built
with `CONFIG_MODULES=y` and `CONFIG_MODVERSIONS` off, which means loadable kernel
modules compiled against the exact 5.4.61 vendor source with matching vermagic
(`5.4.61 SMP preempt mod_unload ARMv7 p2v8`) will load at runtime.

The stock rootfs has no package manager. It has no `wget`, no `curl`, no `git`,
no `gcc`, no `strace`, and no `tcpdump`. It has no firewall. There is no `iptables`,
no `nftables`, and no `ipfw`. The kernel has `CONFIG_NETFILTER` off. Egress traffic
is unrestricted.

## What Creality compiled out of the kernel

The following subsystems are absent from the stock kernel and cannot be used
without loading external modules:

**CAN bus.** `can`, `can-raw`, `can-dev`, `gs_usb`, `slcan`, and `vcan` are all
off. This matters for anyone who wants to use BTT or Mellow USB-CAN adapters
with Klipper CAN toolheads on the stock board.

**USB CDC-ACM.** The `cdc-acm` module is off. Any USB MCU that presents as
`/dev/ttyACM0` (common with BTT and MKS boards) will not enumerate without it.

**Silicon Labs and FTDI serial.** `cp210x` and `ftdi_sio` are off. CP210x and
FTDI USB-serial adapters will not work. CH340/CH341 is the exception: it is
built into the stock kernel, which is why a CH341 USB-RS485 dongle works on
stock without any modification.

All five absent subsystems can be loaded as kernel modules built against the
5.4.61 vendor source. The prebuilt modules in this toolkit's `modules/` directory
were built this way and confirmed loading on a stock Hi. The build recipe and
source references are in `modules/BUILD.md` for anyone who wants to rebuild them
for a different kernel version.

## Cloud services running on stock

By default, the stock Hi runs several services that communicate off-LAN. These
were identified by observing the printer's egress traffic on a monitored network
segment during normal operation and after a cold boot:

- An MQTT client connects to Creality's cloud infrastructure for telemetry and
  remote print management. This connection is established at boot, before any
  print job starts.
- An mDNS advertising service announces the printer on the local network by name.
- An ADB server runs on the standard ADB port.
- A boot sound service generates log spam on startup that is not functional.

None of these are required for printing. The `disable-creality-extras.sh` script
in this toolkit disables the boot sound, ADB, and mDNS advertising. It does not
touch the MQTT client or the print stack.

The `lan-lockdown` script takes a more direct approach. Because there is no
firewall and none can be loaded without kernel modules, it uses iproute2
blackhole routes to null-route all traffic to any destination outside the local
subnet. This stops the MQTT client from reaching Creality's servers without
requiring firewall support. The install script (`install-lan-lockdown.sh`) makes
these routes persistent across reboots.

## What this means for the broader project

The kernel analysis here feeds directly into the custom OS work in
`gitstonelabs/creality-custom-OS`. The stock kernel's driver omissions identified
which CAN, USB serial, and USB CDC-ACM subsystems needed to be preserved or
re-enabled in the mainline 6.6 port. The egress behavior identified which services
needed to be removed from the custom rootfs entirely.

The toolkit is the non-destructive path: it adds back what was removed without
touching the stock firmware. The custom OS is the replacement path: it starts from
an open kernel and ships a rootfs that never contained Creality's cloud services
in the first place.

Both are documented and published under GPL. Neither requires users to trust
Creality's software stack to use their hardware.
