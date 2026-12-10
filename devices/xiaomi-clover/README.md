# Xiaomi Mi Pad 4 (`xiaomi-clover`)

SDA660 (Snapdragon 660), 4 GB RAM, Adreno 512, 1200×1920 8" panel,
64 GB eMMC. 64-bit (aarch64). The kernel is the postmarketOS mainline one
(`linux-postmarketos-qcom-sdm660`), variant `clover` (DTB
`qcom/sda660-xiaomi-clover`, BOE TV080WUM-NX2 panel with the novatek
nt51021 controller, FT5x06 touchscreen), with no patches here. The stock
bootloader starts the boot image directly.

The 10.1" Mi Pad 4 Plus is the same postmarketOS device package but the
`cloverplus` variant: it has a BOE TV101WUM-NX0 panel and an LP8556
backlight on i2c. Flashing the Plus device tree (`sdm660-xiaomi-clover-plus`)
on the 8" tablet leaves the screen black: the panel never probes because the
backlight chip it waits for is not on the board.

Status: `port`. It boots to the shell and the basics work. It is tested
on one tablet only (12/2026).

## Install

Cheip OS replaces Android: everything on the tablet is erased. Back up
first. Never write to the `modem`, `persist` or bootloader partitions.
Steps for the installer are in [`install.json`](install.json). By hand:

1. Unlock the bootloader (`fastboot oem unlock`, in Developer options on
   MIUI).
2. Start fastboot: with the tablet off, hold Volume Down + Power.
3. Write the boot image, the system and vbmeta:

   ```
   fastboot flash boot boot.img
   fastboot flash userdata xiaomi-clover.img
   avbtool make_vbmeta_image --flags 2 --padding_size 4096 --output vbmeta.img
   fastboot flash vbmeta vbmeta.img
   fastboot reboot
   ```

The image is built with postmarketOS, not by hand:

```
pmbootstrap init            # device xiaomi-clover, variant clover, ui cheip
sh scripts/pmaports-cheip.sh
pmbootstrap install          # no --split: this device flashes one combined image
```

(`--split` produces `xiaomi-clover-root.img`/`-boot.img`, which the plain
`fastboot` flasher does not find; `pmbootstrap flasher flash_rootfs` then
stops with "The rootfs has not been generated yet".)

Back to Android: flash a stock MIUI or LineageOS build, with its own
vbmeta, with fastboot.

No login and a black screen? Connect the USB cable: the tablet always
brings up SSH on `172.16.42.1` (user `lou`), even when the shell fails.

## What's here

- [`device.json`](device.json): status, what works, measurements.
- [`pkg/`](pkg): the `cheip-device-xiaomi-clover` package, installed
  next to `postmarketos-ui-cheip`:
  - `shell.env`: plain `linuxkms-*` backends. The screen is on the msm
    DRM driver (DPU), so the Lumia `*-mdp` backends do not apply. FemtoVG
    on the Adreno when `renderD128` exists, software otherwise. Scale
    factor 2 (600 points wide), so the 8" panel is not a phone UI.
  - The package payload (not its post-install) carries `/etc/runlevels/
    default/*` links for `dbus networkmanager bluetooth modemmanager
    polkit acpid cheip-shell cheip-bootcheck cheip-usb`, because
    `pmbootstrap install` uses `apk.static --root`, which never runs
    package post-install scripts. Without the links the tablet boots to
    a console. `cheip-firmware` is left out: it is for the Lumia (it
    stops the `adsp` remoteproc there).
  - `/var/lib/cheip/remote-off` as payload too: cheip-remote (in
    cheip-shell's start_pre) would otherwise replace the USB SSH server
    with a key-only dropbear for the `dev` user whose private key we do
    not have, and the tablet becomes unreachable. With the file the
    normal password sshd stays on `172.16.42.1`.
  - The post-install script repeats both changes for an install done on
    a running system, where apk does run it.

## State (12/2026, one tablet)

Works: boot, panel output on the msm driver at 1200×1920 with the PM660L
WLED backlight, `cheip-shell` on boot with FemtoVG on the Adreno 512
(`renderD128`) at 60 fps, a touchscreen device (FT5x06, taps not yet
confirmed), Wayland apps, Wi-Fi (WCN3990 on `ath10k_snoc`, scans 2.4 and
5 GHz, NetworkManager sees `wlan0`), USB networking and SSH on
`172.16.42.1`.

The `mpss` crash loop that used to take Wi-Fi down was the clover-plus
device tree: it names `modem.mdt` (the Plus modem, which wants IPA and
mobile data), while the Wi-Fi-only Mi Pad 4 runs the `modemnm` image
that this variant's device tree names. With the `sda660-xiaomi-clover`
DTB the modem comes up once, stays up, and WLAN follows.

Not working yet:

- Touch taps are unconfirmed, and `ath10k` logs "invalid MAC address;
  choosing random": the per-device `wlan_mac.bin` is not read yet, so
  the address changes on every boot.
- Audio, sensors and camera are untested.

