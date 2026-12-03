# STM32MP157F-EV1

The evaluation board boots from four devices: microSD, eMMC, Quad-SPI NOR and parallel NAND. This page describes
how each one is built and written.

Upstream U-Boot and Linux have no tree for this board. Both build this layer's `stm32mp157f-ev1.dts`, which is
upstream's `stm32mp157c-ev1-scmi.dts` for the STM32MP157C-EV1, the same board with the C part, plus the F
board's name and the interface to OP-TEE's watchdog. OP-TEE builds `stm32mp157c-ev1-scmi.dts`, and TF-A builds
its own `stm32mp157f-ev1.dts`.

## Boot devices

| Boot device | What to build | How to write it |
|---|---|---|
| microSD | The default SD card image | A card reader, or USB with `flashlayout-sdmmc.tsv` |
| eMMC | The eMMC image, with `WKS_FILE = "stm32mp1-emmc.wks.in"` | USB with `flashlayout-emmc.tsv` |
| Quad-SPI NOR | The default SD card image. Linux boots from the card | USB with `flashlayout-spi_nor.tsv` |
| NAND | A UBI image, see [NAND](#nand) | USB with `flashlayout-raw_nand.tsv` |

Writing over USB needs only `dfu-util` on the PC. [meta-stm32mp1]'s
[programming documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/programming.md) has the
steps and the layout format. The build deploys the four layouts in
`deploy/images/stm32mp157f-ev1/trusted-firmware-a/`.

## The flash partitions

U-Boot's additions for the STM32MP157C-EV1's `-scmi` tree, which this layer's `stm32mp157f-ev1-u-boot.dtsi`
includes, have room for two FIPs and their update metadata in each flash. The two flash layouts in
`recipes-bsp/trusted-firmware-a/files/stm32mp157f-ev1/` follow these partitions. They write
BL2 twice and the first FIP, and they erase the metadata and the other FIP partitions.

| | NOR | NAND |
|---|---|---|
| BL2 | `fsbl1` at 0, `fsbl2` at 0x40000 | `fsbl1` at 0, `fsbl2` at 0x80000 |
| The FIP | `fip-a` at 0x100000 | `fip-a1` at 0x200000 |
| Linux | On the SD card | In the `UBI` partition at 0x1200000 |

In NAND, the FIP is at TF-A's default offset. In NOR it is not, so the machine file sets
`STM32MP_FIP_OFFSETS ?= "SPI_NOR:0x100000"`.

## NOR

When U-Boot was started from NOR, it boots Linux from the SD card (`mmc0`). The NOR layout therefore writes the
SD card too, with the default SD card image. It erases U-Boot's environment partition in the NOR and leaves the
`nor-user` partition as it is.

## NAND

When U-Boot was started from NAND, it boots Linux from UBI. Build the root file system as a UBI image by adding
this to `local.conf`:

```
IMAGE_FSTYPES:append = " ubi"
UBOOT_EXTLINUX_ROOT = "ubi.mtd=UBI root=ubi0:boot rootfstype=ubifs"
```

The machine file has the geometry of the board's NAND (Micron MT29F8G08ABACAH4, 8-bit bus, 4 KiB pages,
256 KiB blocks) in `MKUBIFS_ARGS` and `UBINIZE_ARGS`. The `UBOOT_EXTLINUX_ROOT` line is for NAND only, so build
the SD card and eMMC images without it.

U-Boot keeps its environment in two UBI volumes that the image does not have. U-Boot starts with its built-in
environment, and `saveenv` fails.

The ECC must be the same in every boot stage. By default the boot ROM reads the NAND's page size, block size, bus
width and ECC strength from the chip's ONFI parameter table. If the NAND parameters bit is set in OTP, it reads
them from OTP instead. TF-A reads them the same way. U-Boot and Linux use BCH8, unless their device tree sets
`nand-ecc-strength`, so the device trees must give the later stages the ECC the boot ROM uses. The board's
MT29F8G08ABACAH4 asks for 8-bit ECC, which matches BCH8.

[meta-stm32mp1]: https://github.com/arifbalik/meta-stm32mp1
