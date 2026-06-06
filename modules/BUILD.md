# Building the modules from source

These are ordinary in-tree Linux drivers compiled against the **exact stock kernel** (5.4.61) so their *vermagic* matches and they load on the unmodified printer. The whole job is ~5 minutes once you have the source + a cross-toolchain.

## Prerequisites
- An **ARM cross-toolchain**, e.g. `arm-linux-gnueabihf-gcc` (`sudo apt install gcc-arm-linux-gnueabihf`). Any reasonably modern GCC works (tested with GCC 13).
- The **matching Linux 5.4.61 source tree** for the Hi's SoC (Allwinner **T113 / sun8iw20**). Use Creality's published GPL kernel release for the Hi, or the equivalent Allwinner T113 BSP. The source version **must** be 5.4.61 so struct layouts (and the vermagic) match.
- The **stock kernel `.config`** from *your* printer — grab it live (the stock kernel sets `CONFIG_IKCONFIG_PROC=y`):
  ```bash
  ssh root@<printer-ip> 'zcat /proc/config.gz' > stock.config
  ```
  Using the printer's own config is what guarantees an exact ABI + vermagic match.

## Build
From the kernel source tree:

```bash
export ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf-

# 1. start from the printer's exact stock config
cp /path/to/stock.config .config

# 2. turn ON the drivers we want, as modules
./scripts/config -m USB_ACM -m USB_SERIAL_CP210X -m USB_SERIAL_FTDI_SIO \
                 -m CAN -m CAN_RAW -m CAN_DEV -m CAN_GS_USB -m CAN_SLCAN -m CAN_VCAN

# 3. turn OFF the vendor blobs that don't build on a modern compiler and would
#    otherwise abort the global modpost step (we don't need to rebuild them —
#    the stock kernel already ships them):
./scripts/config -d AIC_WLAN_SUPPORT -d AIC8800_WLAN_SUPPORT \
                 -d AIC8800_BTLPM_SUPPORT -d AIC8800_BTUSB_SUPPORT \
                 -d CRYPTO_DEV_SUNXI -d TOUCHSCREEN_GT9XXNEW_TS

# 4. make the vermagic match stock exactly (an empty .scmversion drops the
#    "+" suffix that setlocalversion would otherwise append on a git tree):
touch .scmversion

# 5. resolve the config, then build the modules
make olddefconfig
make -j"$(nproc)" -k KCFLAGS=-march=armv7-a modules
```

Collect and strip the results:
```bash
mkdir -p out
cp net/can/can.ko net/can/can-raw.ko drivers/net/can/can-dev.ko \
   drivers/net/can/vcan.ko drivers/net/can/slcan.ko drivers/net/can/usb/gs_usb.ko \
   drivers/usb/class/cdc-acm.ko drivers/usb/serial/cp210x.ko drivers/usb/serial/ftdi_sio.ko out/
arm-linux-gnueabihf-strip --strip-debug out/*.ko
```

Verify the vermagic — it **must** read exactly `5.4.61 SMP preempt mod_unload ARMv7 p2v8`:
```bash
strings out/gs_usb.ko | grep -m1 vermagic
```

## The two gotchas (so you don't lose an hour)
1. **`KCFLAGS=-march=armv7-a`** — with a modern GCC, the kernel's `cc-option` arm-arch probe can fall back to `-march=armv5t`, which then makes the assembler reject ARMv7 atomics (`strex`/`dmb ish` "not supported in ARM mode"). Forcing `-march=armv7-a` fixes it without touching the kernel makefiles.
2. **`touch .scmversion`** — without it, `scripts/setlocalversion` tags the build `5.4.61+`, and the `+` makes `insmod` reject the module on a vermagic mismatch.

Everything else is stock kernel behaviour: `CONFIG_MODULES=y` and `CONFIG_MODVERSIONS` **off**, so a matching vermagic is the only requirement to load.
