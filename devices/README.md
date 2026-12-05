# Devices

One folder per device, named by its postmarketOS codename. What goes in a
folder and how to make one: [docs/PORTING.md](../docs/PORTING.md). How a
device's updates are published: [docs/OTA.md](../docs/OTA.md).

| Device | Codename | Status | Maintainer |
|---|---|---|---|
| Lumia 735 | `microsoft-superman-lte` | ready | cheipstudio-cmyk |

The Lumia 735 is still wired straight into `release.yml`, `kernel/`,
`boot/` and `scripts/dtb-lumia.py`; it moves into this folder with the
second device.
