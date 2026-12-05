# Contributing to Cheip OS

Anyone can help: kernel developers, Rust developers, designers,
translators, and people with an old phone and an afternoon to test.

## Where help is needed most

| Area | State | Start here |
|---|---|---|
| Calls, SMS, data, GPS | the modem firmware from Windows is encrypted segment by segment: the MBA is decrypted and boots, the modem image not yet | modem below |
| Display | runs on the picture the firmware left on (simpledrm): the panel can never be switched off | display below |
| Audio | playback works (speaker, earpiece, headphones); the voice call path is ready in `kernel/q6voice` and waits for the modem | audio below |
| Deep sleep and battery | the phone never suspends and the cores never power down (Windows parking protocol) | power below |
| Camera | no sensor driver in mainline | camera below |
| NFC | NXP PN547 found in the ACPI tables, driver in mainline, not wired yet | NFC below |
| Wireless charging | not shown in the UI | wireless charging below |
| New devices | Lumia 830, 640, 640 XL next | [docs/PORTING.md](docs/PORTING.md) |
| Shell and apps | always | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| Translations | English and Italian today | `tools/site_build.py`, `site/app.js`, `shell/ui` |

## Drivers

Every driver task has two halves: the kernel (in `kernel/` or
`devices/<codename>/kernel/`) and the place where the shell shows it.
You can work on either half alone.

Before starting, open an issue saying what you're taking, so two people
don't do the same work.

An AI coding agent with the phone on USB and the stock firmware at hand
speeds driver work up a lot: see
[Porting with an AI agent](docs/PORTING.md#porting-with-an-ai-agent).

### Modem: calls, SMS, mobile data, GPS

- Kernel: the MSM8926 modem runs as a remote processor (`qcom_q6v5_mss`),
  `rmtfs` for its storage, QRTR/QMI to talk to it. The memory map comes from
  the ACPI tables (`scripts/dtb-lumia.py`, part 7: MPSS at 0x08000000, MBA,
  RMTFS at 0x0fd80000).
- Firmware: the Windows files are encrypted with Nokia's SSD scheme. The MBA
  (`qcdsp1v28926.mbn`) decrypts through TrustZone (`kernel/ssd`, service 7)
  and boots. The modem image (`qcdsp28926.mbn`) uses a different IV for every
  segment: finding where TrustZone takes them from is the open part.
  `kernel/ssd/ssdtool.py` has the experiments. Never call SCM service 8 (fuses).
- Userspace: ModemManager. If `mmcli -m any` shows the modem, the shell
  already does the rest: SIM PIN screen, Phone, Messages, mobile data with the
  operator's APN, the Location tile.
- Shell: `shell/src/modem.rs` (all `mmcli` calls), `shell/src/ctl_comm.rs`.
- Test: `mmcli -m any`, then a call and an SMS both ways.

### Display

- Today Linux draws into the picture the firmware left running (simpledrm,
  MDP5 pipe RGB0 fed straight by the GPU, `shell/vendor/i-slint-backend-linuxkms-1.19.1/display/mdpdisplay.rs`).
  Nothing can switch the panel off: with the screen "off" it shows black.
  Stopping the timing engine by hand blanks the panel until a restart.
- Wanted: the mainline MSM DRM driver (MDP5 + DSI on msm8226) with a panel
  driver for the Lumia 735 panel: its init and sleep commands come from the
  Windows display driver files on the phone.
- Test: screen off, then `cat /sys/class/drm/card*/dpms` and the battery
  current.

### Audio

- Kernel: `kernel/0008-ASoC-codecs-add-WCD9306.patch` drives the WCD9306
  codec on SLIMbus; the card is in `scripts/dtb-lumia.py`, part 6.
  Speaker, earpiece and headphones play.
- Calls: `kernel/q6voice` (CS voice on the ADSP, ported from msm8916-mainline
  with SLIMBUS_0 mixers) and `system/cheip-voice`. Switched on with
  `/var/lib/cheip/voice` once the modem runs.
- Userspace: ALSA UCM in `system/ucm/`. Shell: `shell/src/ctl_audio.rs`,
  `shell/src/voice.rs`.
- Test: `aplay -l`, `speaker-test`, then the microphone with `arecord`.

### Power: deep sleep and battery

- The phone never suspends, the cores boot with the Windows parking protocol
  so they never power down (no cpuidle), and the display (above) never turns
  off. Wi-Fi goes into power save with the screen off since 0.6.26.
- Wanted: the display off, cpuidle with power collapse (SPM, warm boot
  through TrustZone), then `echo mem > /sys/power/state` and wake on power
  key, calls and alarms.
- Shell: `shell/src/ctl_battery.rs`, screen off in `shell/src/controller.rs`,
  `system/cheip-helper` (`ui on|off`).
- Test: battery percentage after 3 hours with the screen off.

### NFC

- Kernel: NXP PN547 (ACPI `NFC1`): I2C5 (0xf9927000) at address 0x28, IRQ
  TLMM GPIO 21 rising, enable GPIO 20, firmware GPIO 22, supply S4. Mainline
  driver `nxp-nci-i2c` (`compatible = "nxp,pn547", "nxp,nxp-nci-i2c"`); the
  kernel config needs `CONFIG_NFC_NXP_NCI_I2C`.
- Userspace: `neard`.
- Shell: nothing yet. A Settings switch and reading tags are the first step;
  payments are out of scope.

### Wireless charging

- The receiver usually charges the battery on its own. The work is in
  reporting it: the charger driver or a GPIO tells Linux whether the power
  comes from a pad, and it shows in `/sys/class/power_supply`.
- Shell: `shell/src/ctl_battery.rs` and the battery screen in Settings
  ("Charging wirelessly").
- Test: on a Qi pad, `cat /sys/class/power_supply/*/uevent`.

### Camera

- Kernel: the CSI/ISP drivers (`qcom-camss`) and a driver for the sensor.
- Userspace: libcamera.
- Shell: the Camera app (`CameraApp` in `shell/ui/apps.slint`) already has the screen; it needs a
  stream.

## Getting logs from a phone

- With the phone on USB, a full report is rebuilt every 20 seconds at
  `http://172.16.42.1/log.txt` (`system/cheip-report`).
- SSH over the same cable: `ssh user@172.16.42.1`.
- The last crash: `/sys/fs/pstore` after a restart.

Attach the report to issues and pull requests that touch hardware.

## Working on the shell

```sh
cd shell
cargo run                                                  # 360x640 window
cargo test --no-default-features --features screens --lib  # tests
cargo run --release --no-default-features --features screens --bin cheip-screens -- ../screens
```

The last command renders every screen to PNG. Pull requests that change
the UI include the before and after screenshots.

Rules for the shell:

- No device checks. Read what the hardware offers at run time.
- Anything needing root goes through `system/cheip-helper` and nothing else.
- It has to stay fast on 1 GB of RAM: no new background services, no
  polling under one second.

## Pull requests

1. One topic per pull request.
2. Kernel changes as numbered patch files with a header (what, why, how
   tested), not edits to a kernel tree.
3. Say how you tested: on which device, which version (Settings, About phone),
   and what you saw.
4. By sending a pull request you agree to license it under GPL-3.0-or-later.

Releases, the stable channel and the signing key stay with the project
owner. How updates reach phones is in [docs/OTA.md](docs/OTA.md).

## Questions

Open an issue, or write to cheipstudio@gmail.com.

Questions and coordination happen in the [Telegram group](https://t.me/cheipos) too.
