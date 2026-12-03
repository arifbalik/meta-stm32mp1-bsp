# meta-stm32mp1-bsp

[![CI](https://github.com/arifbalik/meta-stm32mp1-bsp/actions/workflows/ci.yml/badge.svg?branch=blacksail)](https://github.com/arifbalik/meta-stm32mp1-bsp/actions/workflows/ci.yml)
[![Unpatched CVEs in the reference image](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Farifbalik%2Fmeta-stm32mp1-bsp%2Fbadges%2Fcve.json)](https://github.com/arifbalik/meta-stm32mp1-bsp/actions/workflows/ci.yml)
[![Yocto Project 6.1 blacksail](https://img.shields.io/badge/Yocto_Project-6.1_blacksail-2a7ab0)](https://docs.yoctoproject.org)
[![Kits: STM32MP135F-DK, STM32MP157F-DK2, STM32MP157F-EV1](https://img.shields.io/badge/kits-135F--DK_%7C_157F--DK2_%7C_157F--EV1-03234b)](#boards)
[![Built with kas](https://img.shields.io/badge/built_with-kas-6f42c1)](https://kas.readthedocs.io)
[![MIT license](https://img.shields.io/badge/license-MIT-blue)](COPYING.MIT)

Yocto Project machines for STM32MP1 boards, built from upstream TF-A, OP-TEE, U-Boot and Linux on top of
[meta-stm32mp1]. It has STMicroelectronics' current Discovery kits and evaluation board, and it takes other
vendors' STM32MP1 boards too.

Each machine is named after the board's upstream device tree: `MACHINE = "stm32mp135f-dk"` builds for an
STM32MP135F-DK.

This layer also has a ready-to-build [kas](https://kas.readthedocs.io) configuration, `kas/stm32mp135f-dk.yml`. It
builds a reference image for the STM32MP135F-DK: the whole boot chain (TF-A BL2, OP-TEE, U-Boot) and Linux, each
from its upstream project, with trusted boot of the FIP, a firmware TPM and kernel trusted keys sealed by OP-TEE
ready to switch on.

## Boards

| `MACHINE` | Board | Boot devices |
|---|---|---|
| `stm32mp135f-dk` | ST's STM32MP135F Discovery kit | microSD |
| `stm32mp157f-dk2` | ST's STM32MP157F Discovery kit (display, Wi-Fi/Bluetooth) | microSD |
| `stm32mp157f-ev1` | ST's STM32MP157F evaluation board | microSD, eMMC, Quad-SPI NOR, NAND |

ST's older STM32MP1 kits (STM32MP157A-DK1, STM32MP157C-DK2, STM32MP157C-ED1 and STM32MP157C-EV1) are obsolete or
not recommended for new designs, and this layer does not support them.

The device trees each stage builds:

| `MACHINE` | TF-A | OP-TEE | U-Boot, Linux |
|---|---|---|---|
| `stm32mp135f-dk` | `stm32mp135f-dk` | `stm32mp135f-dk-plus` (this layer) | `stm32mp135f-dk-plus` (this layer: upstream's tree plus what the kit needs) |
| `stm32mp157f-dk2` | `stm32mp157f-dk2` | `stm32mp157c-dk2-scmi` | `stm32mp157f-dk2` |
| `stm32mp157f-ev1` | `stm32mp157f-ev1` | `stm32mp157c-ev1-scmi` | `stm32mp157f-ev1` (this layer) |

## Quick start with kas

### What you need

- A Linux PC with Docker or Podman. The build runs inside the kas container (Debian), so the host distribution
  does not matter.
- [kas](https://kas.readthedocs.io), for example `uv tool install kas` or `pip install kas`.
- About 100 GB of free disk space for downloads, shared state and the build.
- An STM32MP135F-DK, a microSD card and a USB cable for the console.

### Build

```bash
mkdir stm32mp1 && cd stm32mp1
git clone -b blacksail https://github.com/arifbalik/meta-stm32mp1-bsp
kas-container build meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml
```

kas checks out meta-stm32mp1, bitbake, OpenEmbedded-Core, meta-arm and meta-openembedded into the directory it
runs in, next to this layer, and builds `core-image-full-cmdline` for the STM32MP135F-DK into `build/`. It leaves
this layer's own checkout alone.

### Flash

```bash
cd build/tmp-blacksail/deploy/images/stm32mp135f-dk      # tmp-master on master
lsblk                     # find the card, for example /dev/sdX, and check twice
sudo bmaptool copy core-image-full-cmdline-stm32mp135f-dk.rootfs.wic /dev/sdX
```

If your desktop mounts a partition of the card while writing, unmount it first (`udisksctl unmount -b /dev/sdX5`).

### Boot

1. Set the boot switches to SD card (see the kit's user manual, UM2993) and insert the card.
2. Connect the ST-Link USB port to your PC and open its serial port at 115200 baud (`/dev/ttyACM0` on Linux).
3. Power the kit and log in as `root`, with no password. This works because the default build is a development
   build, see the `dev` option below.

To use the whole card, grow the root file system on the PC: `sudo growpart /dev/sdX 5 && sudo resize2fs /dev/sdX5`.

[docs/working-with-the-board.md](docs/working-with-the-board.md) covers what comes after the first boot:
connecting over Ethernet, Wi-Fi and USB, updating the kernel, the boot chain or single packages without removing
the card, installing packages from your build with opkg, and developing kernel patches. What the reference image
contains, and why, is described in [docs/reference-image.md](docs/reference-image.md).

## Building with kas

### Build output

Everything lands in `build/tmp-<branch>/deploy/images/<machine>/`:

| File | What |
|---|---|
| `<image>-<machine>.rootfs.wic`, `.wic.bmap` | The SD card image, and its block map for `bmaptool` |
| `trusted-firmware-a/fip.bin` | The FIP: OP-TEE, U-Boot, U-Boot's device tree and TF-A's firmware configuration. With `trusted-boot`, also the certificates. |
| `trusted-firmware-a/tf-a-<dt>-<device>.stm32` | TF-A BL2, one per boot device (`tf-a-stm32mp135f-dk-sdmmc.stm32` for the STM32MP135F-DK) |
| `optee/`, `u-boot*` | OP-TEE and U-Boot on their own |
| `zImage`, `<dt>.dtb` | The kernel and its device tree (`stm32mp135f-dk-plus.dtb` for the STM32MP135F-DK) |

### Other kits and images

```bash
KAS_MACHINE=stm32mp157f-dk2 KAS_TARGET=core-image-minimal kas-container build meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml
kas-container shell meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml   # a bitbake shell, e.g. for menuconfig
```

### Branches

Each Yocto Project release this layer supports has a branch of its own, as upstream layers do:

| Branch | What the kas file builds |
|---|---|
| `master` | The head of every upstream layer's `master` branch. Not pinned: `kas-container build --update` fetches the newest code, so two builds can differ. `kas-container lock` records the commits in a `.lock.yml` file next to the kas file, which kas reads on every later run: the build is then pinned, and `--update` fetches nothing new until you delete that file. |
| `blacksail` | The Yocto Project 6.1 "blacksail" stable branches, at pinned commits. |

Build on `blacksail`. `master` follows the upstream master branches for development and can stop parsing when
upstream changes, until the layers catch up.

The branches' kas files differ only in which upstream branches and commits they name. Linux is the release's
default linux-yocto. Each branch builds into its own directory (`build/tmp-blacksail`, `build/tmp-master`), so
their package feeds never mix, and downloads and shared state in `build/` are shared. Both branches use the same
checkouts next to this layer, so builds of the two cannot run at the same time.

The Yocto Project 6.0 LTS (wrynose) is not supported. meta-stm32mp1's documentation explains why.

### Build options

Options are switched on in the kas file, in one line:

```yaml
DISTROOVERRIDES:append = ":dev"
```

List the options you want, separated by colons, for example `":dev:trusted-boot"`, or `""` for none. Each
option's settings sit in a block of its name and apply only while the option is in that line.

| Option | Default | What it does |
|---|---|---|
| `dev` | on | Development build: `root` logs in without a password on the console and over ssh (never use this for a product), debug tools, and `rm_work` to save disk space (leave it out for `devtool` or for debugging a recipe). |
| `init-systemd` | off | systemd instead of sysvinit. The network is then systemd-networkd's, and systemd feeds the watchdog. See [the reference image](docs/reference-image.md#init-system). |
| `spdx` | off | The fullest SPDX 3.0.1 SBOM OpenEmbedded-Core can write: every source file and which were compiled, all known CVEs with their status, the kernel configuration and more. Larger, slower, and no longer reproducible. |
| `cve` | off | A CVE report for the image, checked against current cvelistV5 and NVD data. The first run clones about 8 GB. |

These options switch on features that meta-stm32mp1 leaves to the product. Its
[security](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/security.md) and
[further configuration](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/further-configuration.md)
pages explain each one:

| Option | Default | What it does |
|---|---|---|
| `trusted-boot` | off | TF-A signs the FIP and BL2 verifies it. TF-A makes a new root key in every build. For a fixed key, set `STM32MP_ROT_KEY` to the path of the key file, as seen inside the kas container. |
| `fip-encrypt` | off | Trusted boot, and OP-TEE encrypted in the FIP. STM32MP13 only. The key is `FIP_ENC_KEY` and the nonce is `FIP_ENC_NONCE`. The default key is all zeros, which is what a new device has in its fuses, so the image boots without a fuse write. |
| `optee-hardened` | off | Builds OP-TEE with three development defaults off: fuse writes from U-Boot and Linux, the core's debug checks, and the embedded tests. Leave it off to run `xtest`, which needs the embedded tests. |
| `rpmb` | off | Builds OP-TEE with its RPMB file system, for a board with an eMMC, and tee-supplicant without its RPMB emulation, so the data goes to the eMMC. `RPMB_DEV_ID` is the eMMC's number in Linux, 1 by default. The option does not program the RPMB key. |
| `signed-fit` | off | Trusted boot, and U-Boot boots only a signed FIT image of the kernel and its device tree, with a fixed boot command and no stored environment. The build makes the signing key in `build/fit-keys` the first time. For your own key, set `UBOOT_SIGN_KEYDIR`, `UBOOT_SIGN_KEYNAME` and `FIT_GENERATE_KEYS = "0"`. |
| `rt` | off | The PREEMPT_RT kernel (`linux-yocto-rt`), with `rt-tests` and `stress-ng` in the image to measure latency. |
| `uart-programmer` | off | Also builds the BL2 that the boot ROM loads over UART. |
| `gpu` | off | Builds mesa with the etnaviv driver, for the STM32MP157's GPU. It has an effect only in an image with graphics. |

Set a variable such as `FIP_ENC_KEY` in a block of your own under `local_conf_header` in the kas file.

### Working on the layers

kas never runs git in this layer's checkout, because the kas file is part of it: edit, commit and build as you
like.

kas checks meta-stm32mp1 out again on every run: at the commit named in the kas file, or on `master` at the head
of the upstream branch. A local commit drops off the branch and is left only in the reflog. Only a checkout with
unstaged changes is left alone. To develop meta-stm32mp1, take it out of kas's hands with a kas file of your own,
`kas/local.yml`, which git ignores:

```yaml
header:
  version: 20

repos:
  meta-stm32mp1:
    url: null
    path: meta-stm32mp1
```

1. Build with `kas-container build meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml:meta-stm32mp1-bsp/kas/local.yml`. A
   repository without a `url` gets no git operations from kas, so your branches and commits in `meta-stm32mp1/`
   stay as they are.
2. Edit, commit and build in that checkout as often as you need.
3. To build the result with the kas file alone, push the commit to the branch that the kas file names for
   meta-stm32mp1, and then set its `commit:` line to it. kas refuses a commit that is not on that branch.

Delete `build/` for a clean build.

## Using the layer without kas

1. Add [meta-stm32mp1] and this layer to `bblayers.conf`, together with [meta-stm32mp1]'s dependencies:

   ```bash
   bitbake-layers add-layer meta-arm/meta-arm-toolchain meta-arm/meta-arm meta-stm32mp1 meta-stm32mp1-bsp
   ```

2. Set the machine in `local.conf` and build:

   ```bash
   echo 'MACHINE = "stm32mp135f-dk"' >> conf/local.conf
   bitbake core-image-full-cmdline
   ```

3. Write the SD card image to a microSD card. Use a card you can erase, and check the device name twice:

   ```bash
   sudo bmaptool copy tmp*/deploy/images/stm32mp135f-dk/core-image-full-cmdline-stm32mp135f-dk.rootfs.wic /dev/sdX
   ```

4. Set the kit's boot switches to SD card (the STM32MP135F-DK's are described in its user manual, UM2993), insert
   the card and power the kit. The console is on the ST-Link USB port at 115200 baud (`/dev/ttyACM0` on Linux).

Every kit builds an SD card image (`stm32mp1-sdcard.wks.in`). On the EV1, `WKS_FILE = "stm32mp1-emmc.wks.in"`
builds an eMMC image instead; [meta-stm32mp1]'s
[image layout documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/image-layouts.md)
explains how to install it.

Every kit can also be written from a PC over USB with `dfu-util`, without a card reader. [meta-stm32mp1]'s
[programming documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/programming.md) has the
steps. The EV1 has its USB OTG connector on its motherboard. Its eMMC, Quad-SPI NOR and NAND are written the same
way, see [docs/stm32mp157f-ev1.md](docs/stm32mp157f-ev1.md).

## STM32MP135F-DK

OP-TEE, U-Boot and Linux build this layer's `stm32mp135f-dk-plus.dts`, which includes upstream's
`stm32mp135f-dk.dts` and adds what the kit is missing. With it the kit gets:

- Both Ethernet ports, in U-Boot and Linux.
- CPU frequency scaling (650 and 900 MHz, 1 GHz as boost) and thermal protection.
- The display with its backlight, and the touchscreen.
- Wi-Fi and Bluetooth (Murata 1DX), with a firmware workaround for WPA2.
- The camera (GC2145 sensor through the MIPID02 bridge).
- OP-TEE's watchdog, fed by Linux.

The details, including how to set up Wi-Fi and the camera on the board, are in
[docs/stm32mp135f-dk.md](docs/stm32mp135f-dk.md).

## STM32MP157F kits

On the STM32MP15, the `-scmi` device trees make OP-TEE the SCMI server for clocks, resets and regulators. U-Boot's
documentation recommends them when OP-TEE is in the boot chain. Linux's and U-Boot's tree for the STM32MP157F-DK2
is such a tree.

TF-A has a tree for each F kit. OP-TEE has none, so it builds the `-scmi` tree of the STM32MP157C kit on the same
board (`STM32MP_OPTEE_DT` in the machine files). Upstream U-Boot and Linux have no STM32MP157F-EV1 tree. This
layer's `stm32mp157f-ev1.dts` is upstream's `stm32mp157c-ev1-scmi.dts` with the F board's name and the interface to
OP-TEE's watchdog. U-Boot gets a `-u-boot.dtsi` for each F kit that includes the C kit's. The DK2's also lists the
C board's compatible, because U-Boot's board code frees I2C1 for the touchscreen only on a board it knows as a DK2.

Both kits get `recipes-kernel/linux/files/stm32mp157-kits.cfg`, with what `multi_v7_defconfig` lacks for them: the
Realtek Ethernet PHY driver (an RTL8211F on the DK2, an RTL8211EG on the EV1, whose RGMII delays the generic PHY
driver leaves as strapped), the EV1's camera sensor (OV5640), and the driver for OP-TEE's watchdog, which TF-A
starts on both. The other chips that their device trees describe (audio codec, HDMI bridge, panels, touchscreen,
Wi-Fi, USB hub, GPU) have drivers there already.

## Adding a board

This layer takes STM32MP1 boards from any vendor.

1. Add `conf/machine/<machine>.conf`, named after the board's upstream device tree if it has one.
2. In it, `require conf/machine/include/stm32mp13.inc` or `stm32mp15.inc`. ST's kits then require
   `conf/machine/include/stm32mp1-st-kit.inc`, with their boot devices and image type. Another vendor's board sets
   those in its machine file, or in an include of its own when it has several boards.
3. `STM32MP_DT` names the device tree that every stage builds. A stage whose tree differs gets its own variable
   (`STM32MP_TFA_DT`, `STM32MP_OPTEE_DT`, `STM32MP_UBOOT_DT`, `STM32MP_LINUX_DT`). Set them before the `require`.
   [meta-stm32mp1]'s
   [board porting documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/board-porting.md)
   explains them.
4. If the board boots from more than microSD, set `STM32MP_BOOT_DEVICES` before the `require`.
5. Add the board's chips in a kernel fragment, any device tree of its own as for the STM32MP135F-DK, and a page in
   `docs/`.

## Dependencies

| Layer | URI | Branch for blacksail | Branch for master |
|---|---|---|---|
| meta-stm32mp1 | https://github.com/arifbalik/meta-stm32mp1 | blacksail | master |
| bitbake | https://git.openembedded.org/bitbake | 2.20 | master |
| openembedded-core (`meta`) | https://git.openembedded.org/openembedded-core | blacksail | master |
| meta-arm (`meta-arm`, `meta-arm-toolchain`) | https://git.yoctoproject.org/meta-arm | blacksail | master |

Build on `blacksail`. `master` follows the upstream master branches for development and can stop parsing when
upstream changes, until this layer catches up.

This layer's priority (7) is above [meta-stm32mp1]'s (6), so a kit's kernel fragments apply after the SoC's.

Optional: the camera's `media-ctl` tool comes from meta-oe's `v4l-utils`. The kas file also adds meta-oe,
meta-python and meta-networking for the reference image's packages.

## Maintainers

- arifbalik <arifbalik@outlook.com>

## Contributing

Send patches against `blacksail` to the maintainer with `git send-email`, subject prefix
`[meta-stm32mp1-bsp][PATCH]`. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

## Security

Report vulnerabilities privately by email to the maintainer, see [SECURITY.md](SECURITY.md).

## License

MIT, see [COPYING.MIT](COPYING.MIT). The device trees carry the licenses of the upstream files they include:
GPL-2.0-or-later OR BSD-3-Clause.

[meta-stm32mp1]: https://github.com/arifbalik/meta-stm32mp1
