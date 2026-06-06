# creality-hi-toolkit

**Put back what Creality stripped out of the stock Creality Hi OS: the drivers it compiled out of the kernel, the dev tools it removed, and, if you want, your privacy. No custom kernel, no reflash, reversible.**

Creality ships the Hi on a locked-down OpenWrt/Tina build (Linux 5.4.61) with CAN and most USB-serial chips compiled out, no package manager, no dev tools, and a stack that phones home to Creality Cloud. This toolkit adds those back as loadable kernel modules and UDISK-resident packages, and leaves the stock rootfs intact. Everything here is reversible, and the companion [creality-hi-recovery](https://github.com/gitstonelabs/creality-hi-recovery) repo restores a printer to stock over USB if anything goes wrong.

> Unofficial community tooling. Not affiliated with Creality, and it may void your warranty. It adds drivers and userspace packages and can change the printer's networking. You accept the risk.

## Choose your setup

| Option | Drivers | Dev tools (Entware) | Creality Cloud | Guide |
|---|---|---|---|---|
| A. Private | yes | yes | cut off (off-LAN lockdown) | [docs/guide-private.md](docs/guide-private.md) |
| B. Cloud kept | yes | yes | stays connected | [docs/guide-cloud.md](docs/guide-cloud.md) |
| C. Drivers only | yes | no | unchanged | [docs/guide-drivers-only.md](docs/guide-drivers-only.md) |

All three start from a stock Hi over SSH and need no reflash. A and B install Entware to `/opt` on the UDISK. A additionally disables Creality's non-essential services and blackholes all off-LAN traffic, so nothing leaves your network.

## What is in here

- `modules/` - the CAN and USB-serial kernel modules (prebuilt for 5.4.61), `install_hi_modules.sh`, and a from-source recipe in [modules/BUILD.md](modules/BUILD.md).
- `scripts/setup-entware.sh` - installs Entware and a dev-tool set (opkg, wget, git, nano, vim, htop, tcpdump, gdb, strace, less) to `/opt` on the UDISK.
- `scripts/disable-creality-extras.sh` - turns off the boot-sound log spam, unused ADB, and LAN mDNS advertising. Reversible, and it does not touch the print stack or the touchscreen.
- `scripts/lan-lockdown` and `scripts/install-lan-lockdown.sh` - the off-LAN egress block (iproute2 blackhole routes, since Creality removed every firewall) and its boot-persistence installer.

## The drivers

| Add | Modules | Gets you |
|---|---|---|
| CAN bus | `can`, `can-raw`, `can-dev`, `gs_usb`, `slcan`, `vcan` | BTT U2C or candleLight USB-CAN as `can0` for Klipper CAN toolheads |
| USB CDC-ACM | `cdc-acm` | USB MCUs as `/dev/ttyACM0` |
| Silicon Labs / FTDI | `cp210x`, `ftdi_sio` | CP210x and FTDI dongles as `/dev/ttyUSB0` |

CH340/CH341 is already built into the stock kernel. The modules load because stock has `CONFIG_MODULES=y` with `CONFIG_MODVERSIONS` off, so a module only has to match the kernel vermagic (`5.4.61 SMP preempt mod_unload ARMv7 p2v8`); these are built against the exact 5.4.61 vendor source. A different kernel version means rebuilding from source, see [modules/BUILD.md](modules/BUILD.md).

## License

GPL-2.0. The kernel modules are derivatives of the Linux kernel, and the full from-source recipe is included as required. The scripts are gitStoneLabs original work under the same license. See [LICENSE](LICENSE).
