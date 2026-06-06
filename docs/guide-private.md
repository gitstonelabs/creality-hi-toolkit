# Option A: full toolkit, off-LAN privacy

Adds the drivers and dev tools, then cuts the printer off from everything except your LAN: no Creality Cloud, no telemetry, no off-LAN traffic at all. Pick this for a private, self-hosted printer.

## What you get

- Everything in Option B (drivers plus Entware dev tools).
- Creality's non-essential services disabled: the boot-sound log spam, unused ADB, and LAN mDNS advertising.
- An egress lockdown. The printer reaches your router, your PC, and local services, and nothing else. Creality Cloud, the app's phone-home, and OTA are blackholed. Creality stripped every firewall (`iptables`, `nft`, `fw3`) out of the OS, so this uses iproute2 blackhole routes instead.

## Order matters

Install Entware before the lockdown. The lockdown blocks the internet, and Entware needs it to download.

## Steps

1. Copy this repo to the printer and SSH in as root. The printer needs internet through step 3.
2. Drivers:

   ```sh
   cd /path/to/creality-hi-toolkit/modules && sh install_hi_modules.sh
   ```

3. Dev tools, with the internet still on:

   ```sh
   cd ../scripts && sh setup-entware.sh
   ```

4. Disable the non-essential Creality services:

   ```sh
   sh disable-creality-extras.sh
   ```

5. Install the egress lockdown and turn it on:

   ```sh
   sh install-lan-lockdown.sh
   lan-lockdown on
   ```

   It re-applies on every boot and network restart from now on.

## Living with the lockdown

- Check it: `lan-lockdown status`. Toggle it: `lan-lockdown off` / `lan-lockdown on`.
- To install more packages later, the lockdown has to be off while the download runs: `lan-lockdown off`, `opkg install ...`, then `lan-lockdown on`.
- NTP is off-LAN, so the clock will not sync while the lockdown is on. If your router serves NTP, point the printer at it (the `disable-creality-extras.sh` output prints the exact command for your gateway). Otherwise set the clock by hand with `date -s "YYYY-MM-DD HH:MM:SS"`.

## Verify

- `lan-lockdown status` shows ON with the two blackhole routes present.
- Your router and SSH still work. `ping 8.8.8.8` fails. The Creality app can no longer reach the printer.

If anything goes wrong at a deeper level, the companion [creality-hi-recovery](https://github.com/gitstonelabs/creality-hi-recovery) repo restores the printer to stock over USB. Keep it on hand before you start.
