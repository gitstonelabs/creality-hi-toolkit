# Option C: drivers only

The simplest setup. Adds the CAN and USB-serial drivers Creality compiled out of the stock kernel. No dev tools, no network changes, nothing else touched.

## What you get

- CAN: a USB-CAN adapter (BTT U2C, candleLight) comes up as `can0` for Klipper CAN toolheads.
- USB serial: USB MCUs as `/dev/ttyACM0`, CP210x and FTDI dongles as `/dev/ttyUSB0`. CH340/CH341 already works on stock.

## Steps

1. Copy this repo to the printer (a USB stick mounts at `/mnt/UDISK`, or use `scp -r`), then SSH in as root.
2. Install the modules:

   ```sh
   cd /path/to/creality-hi-toolkit/modules
   sh install_hi_modules.sh
   ```

3. Verify:

   ```sh
   uname -r                                       # should be 5.4.61
   ip link                                        # a plugged USB-CAN adapter shows can0
   ls /dev/ttyACM* /dev/ttyUSB*
   ip link set can0 up type can bitrate 1000000   # BTT U2C default; match your toolhead
   ```

The modules auto-load on every boot. Undo with the `rmmod` line the installer prints.

Running a kernel other than 5.4.61? Build the modules from source against your kernel: see [../modules/BUILD.md](../modules/BUILD.md).
