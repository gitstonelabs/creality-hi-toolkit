# Option B: full toolkit, Creality Cloud kept

Adds the drivers Creality compiled out and the dev tools it stripped, while leaving the printer's internet access and Creality Cloud and app working. Pick this if you still want the Creality app or cloud.

## What you get

- Everything in Option C (CAN and USB-serial drivers).
- A real package manager and dev tools installed to `/opt` on the UDISK: `opkg`, `wget`, `git`, `nano`, `vim`, `htop`, `tcpdump`, `gdb`, `strace`, `less`. The stock rootfs is left alone.
- Creality Cloud, the app, and OTA stay connected. No lockdown is applied.

## Steps

1. Copy this repo to the printer and SSH in as root. The printer needs internet for step 3.
2. Drivers:

   ```sh
   cd /path/to/creality-hi-toolkit/modules && sh install_hi_modules.sh
   ```

3. Dev tools (Entware):

   ```sh
   cd ../scripts && sh setup-entware.sh
   ```

   Log out and back in for the `PATH`, or call tools as `/opt/bin/<tool>`. Install more later with `opkg update && opkg install <package>`.

4. Optional, trim log spam without touching the cloud:

   ```sh
   sh disable-creality-extras.sh
   ```

   This turns off the boot-sound spam, unused ADB, and LAN mDNS advertising. It does not disable Creality Cloud or the app. Reverse with `sh disable-creality-extras.sh enable`.

## Verify

- `opkg --version` and `git --version` run.
- `ip link` shows `can0` with a USB-CAN adapter plugged in.
- The Creality app and cloud still connect.

If anything goes wrong at a deeper level, the companion [creality-hi-recovery](https://github.com/gitstonelabs/creality-hi-recovery) repo restores the printer to stock over USB.
