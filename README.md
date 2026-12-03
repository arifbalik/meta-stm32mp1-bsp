# meta-stm32mp1-st

Yocto Project machines for STMicroelectronics' STM32MP1 Discovery kits and evaluation boards, built from
upstream TF-A, OP-TEE, U-Boot and Linux on top of [meta-stm32mp1].

Each machine is named after the kit's upstream device tree: `MACHINE = "stm32mp135f-dk"` builds for an
STM32MP135F-DK.

## Supported kits

| `MACHINE` | Kit | Boot devices |
|---|---|---|
| `stm32mp135f-dk` | STM32MP135F Discovery kit | microSD |
| `stm32mp157a-dk1` | STM32MP157A Discovery kit | microSD |
| `stm32mp157c-dk2` | STM32MP157C Discovery kit (display, Wi-Fi/Bluetooth) | microSD |
| `stm32mp157c-ed1` | STM32MP157C evaluation daughterboard | microSD, eMMC |
| `stm32mp157c-ev1` | STM32MP157C evaluation board (ED1 on its motherboard) | microSD, eMMC, Quad-SPI NOR, NAND |

The device trees each stage builds:

| `MACHINE` | TF-A | OP-TEE, U-Boot, Linux |
|---|---|---|
| `stm32mp135f-dk` | `stm32mp135f-dk` | `stm32mp135f-dk-plus` (this layer: upstream's tree plus what the kit needs) |
| `stm32mp157a-dk1` | `stm32mp157a-dk1` | `stm32mp157a-dk1-scmi` |
| `stm32mp157c-dk2` | `stm32mp157c-dk2` | `stm32mp157c-dk2-scmi` |
| `stm32mp157c-ed1` | `stm32mp157c-ed1` | `stm32mp157c-ed1-scmi` |
| `stm32mp157c-ev1` | `stm32mp157c-ev1` | `stm32mp157c-ev1-scmi` |

## Quick start

1. Add [meta-stm32mp1] and this layer to `bblayers.conf`, together with [meta-stm32mp1]'s dependencies:

   ```bash
   bitbake-layers add-layer meta-arm/meta-arm-toolchain meta-arm/meta-arm meta-stm32mp1 meta-stm32mp1-st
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

Every kit builds an SD card image (`stm32mp1-sdcard.wks.in`). On the ED1 and EV1,
`WKS_FILE = "stm32mp1-emmc.wks.in"` builds an eMMC image instead; [meta-stm32mp1]'s
[image layout documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/image-layouts.md)
explains how to install it.

Every kit except the ED1 can also be written from a PC over USB with `dfu-util`, without a card reader.
[meta-stm32mp1]'s
[programming documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/programming.md) has the
steps. The ED1 has no USB OTG connector. The EV1 has one on its motherboard. The EV1's eMMC, Quad-SPI NOR and
NAND are written the same way, see [docs/stm32mp157c-ev1.md](docs/stm32mp157c-ev1.md).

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

## STM32MP15 kits: the `-scmi` device trees

On the STM32MP15, the `-scmi` device trees make OP-TEE the SCMI server for clocks and resets. U-Boot's documentation
recommends them when OP-TEE is in the boot chain. With the plain trees, U-Boot would also keep its
environment in the `fip` partition instead of `u-boot-env`. TF-A has no `-scmi` trees, so BL2 builds the plain
one.

Both names are defaults in `conf/machine/include/stm32mp1-st-kit.inc` (`STM32MP_DT ?= "${MACHINE}-scmi"`,
`STM32MP_TFA_DT ?= "${MACHINE}"`), so the MP15 machine files set neither.

The DK1, DK2 and EV1 also get `recipes-kernel/linux/files/stm32mp157-kits.cfg`, with what `multi_v7_defconfig`
lacks for them: the Realtek Ethernet PHY driver and the EV1's camera sensor (OV5640). The DK1 and DK2 have an
RTL8211F PHY and the EV1 an RTL8211EG, and the generic PHY driver leaves their RGMII delays as strapped. The other
chips that their upstream device trees describe (audio codec, HDMI bridge, panels, touchscreen, Wi-Fi, USB hub,
GPU) have drivers there already.

## Kits not included

The STM32MP157F-DK2, STM32MP157F-ED1 and STM32MP157F-EV1: TF-A has their device trees, OP-TEE does not, and Linux
has none for the ED1 and EV1. The DK2 could be supported with per-stage device tree names.

## Adding an ST kit

1. Add `conf/machine/<upstream device tree name>.conf`.
2. In it, `require conf/machine/include/stm32mp13.inc` or `stm32mp15.inc`, then
   `conf/machine/include/stm32mp1-st-kit.inc`.
3. The kit include builds TF-A from the upstream tree named after the machine, and the other stages from its
   `-scmi` tree. A kit with a tree of its own sets `STM32MP_DT` before the `require`, as `stm32mp135f-dk.conf` does.
4. If the kit boots from more than microSD, set `STM32MP_BOOT_DEVICES` before the `require`.
5. Add the kit's chips in a kernel fragment, and any device tree changes as for the STM32MP135F-DK.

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

Optional: the camera's `media-ctl` tool comes from meta-oe's `v4l-utils`.

## Maintainers

- arifbalik <arifbalik@outlook.com>

## Contributing

Send patches against `blacksail` to the maintainer with `git send-email`, subject prefix
`[meta-stm32mp1-st][PATCH]`. Follow the Yocto Project's
[patch guidelines](https://docs.yoctoproject.org/contributor-guide/submit-changes.html), and run
`yocto-check-layer` before sending.

## Security

Report vulnerabilities privately by email to the maintainer, arifbalik <arifbalik@outlook.com>. Include the
affected files and branch and how to reproduce the issue, and do not open a public issue or send a public patch
before you have an answer.

## License

MIT, see [COPYING.MIT](COPYING.MIT). The device trees carry the licenses of the upstream files they include:
GPL-2.0-or-later OR BSD-3-Clause.

[meta-stm32mp1]: https://github.com/arifbalik/meta-stm32mp1
