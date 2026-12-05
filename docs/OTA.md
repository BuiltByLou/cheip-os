# Updates, channels and ports

## Who does what

| | Device maintainer | Owner (Cheip Studio) |
|---|---|---|
| Kernel, drivers, device tree, boot chain of one device | yes, in `devices/<codename>/` | only for his own devices |
| Shell, system apps, Store, site, installer | no | yes |
| Releases and the signing key | no | yes |
| Saying a release works on the device | yes (`tested` in `device.json`) | for his own devices |
| Putting a release on the stable channel | no | yes (`STABLE`) |

Nobody touches the other's part.

## How a port becomes official

1. **Fork.** Anyone can fork and work on a phone. Nothing to do for the owner.
2. **Pull request.** The maintainer opens one that adds only `devices/<codename>/` (see [PORTING.md](PORTING.md)). *Device check* runs on it: the folder must be complete and touch nothing else.
3. **Merge, once.** The owner merges the first pull request of a new device. From then on that folder is the maintainer's.
4. **Later changes go in by themselves.** A pull request from the maintainer named in `device.json`, touching only that folder, merges itself when *Device check* is green (*Device merge* workflow). Two things always wait for the owner: anything outside the folder, and moving the device to `ready`.

## Releases and channels

1. The owner changes `RELEASE`. The release builds the shell and the apps once, and every device's kernel and boot files, all signed with the one key that lives only in this repository's secrets. Maintainers never sign.
2. The release goes to the **test** channel for every device. Phones with Test updates on (Settings, Developer options) get it.
3. Each maintainer installs it on their phone and, if it works, sets `"tested": "<version>"` in their `device.json` (a pull request that merges itself).
4. The owner writes a version in `STABLE`. Every `ready` device whose `tested` is that version (or newer) moves to it. A device not tested yet stays on its previous stable version: one broken port never holds the others back, and never reaches its users.

The web installer gives each device its stable version: the same one its phones get over the air.

## Device status

| `status` | Test channel | Stable channel | Installer |
|---|---|---|---|
| `port` | yes | no | not listed |
| `preview` | yes | no | listed as Preview |
| `ready` | yes | yes, when tested | listed |

## The installer finds the phone

The installer page asks the browser for the phone on the USB cable and matches its name against `site/devices.json` (USB product names, model numbers, fastboot product). It then shows that phone's status and steps, or the way to ask for it. A new device adds its match rules there.

## Unofficial builds

A fork that wants its own channel generates its own key (`scripts/gen-key.sh`), sets it as its own `CHEIP_APK_KEY` secret and points `DEFAULT_MANIFEST` in `shell/src/update.rs` and the repository in `packaging/postmarketos-ui-cheip/postmarketos-ui-cheip.post-install` at its own Pages URL. Its builds must say they are unofficial. Phones running official builds never install them, and the other way round.

## What is built so far

- [x] Channels test and stable, `STABLE` file, installer on stable
- [x] *Device check* and *Device merge* workflows, `devices/` folders, `tested` field
- [x] Installer that recognises the phone
- [ ] Release matrix over `devices/` (today the Lumia 735 is built directly by `release.yml`)
- [ ] Per-device repositories `ota/<channel>/devices/<codename>/` and per-device stable versions
- [ ] The Lumia 735 files moved into `devices/microsoft-superman-lte/`

The open items go in when the second device arrives: until then there is nothing to choose between.
