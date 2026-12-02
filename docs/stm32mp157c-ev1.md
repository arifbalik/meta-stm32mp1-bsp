# STM32MP157C-EV1

The evaluation board boots from four devices: microSD, eMMC, Quad-SPI NOR and parallel NAND. This page describes
how each one is built and written.

## Boot devices

| Boot device | What to build | How to write it |
|---|---|---|
| microSD | The default SD card image | A card reader, or USB with `flashlayout-sdmmc.tsv` |
| eMMC | The eMMC image, with `WKS_FILE = "stm32mp1-emmc.wks.in"` | USB with `flashlayout-emmc.tsv` |
| Quad-SPI NOR | The default SD card image. Linux boots from the card | USB with `flashlayout-spi_nor.tsv` |
| NAND | A UBI image, see [NAND](#nand) | USB with `flashlayout-raw_nand.tsv` |

Writing over USB needs only `dfu-util` on the PC. [meta-stm32mp1]'s
[programming documentation](https://github.com/arifbalik/meta-stm32mp1/blob/master/docs/programming.md) has the
steps and the layout format. The build deploys the four layouts in
`deploy/images/stm32mp157c-ev1/trusted-firmware-a/`.

## The flash partitions

U-Boot's `stm32mp157c-ev1-scmi` device tree has room for two FIPs and their update metadata in each flash. The
two flash layouts in `recipes-bsp/trusted-firmware-a/files/stm32mp157c-ev1/` follow its partitions. They write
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

The machine file has the geometry of the board's NAND (Micron MT29F8G16ABACA, 4 KiB pages, 256 KiB blocks) in
`MKUBIFS_ARGS` and `UBINIZE_ARGS`. The `UBOOT_EXTLINUX_ROOT` line is for NAND only, so build the SD card and
eMMC images without it.

Two things are known to be open:

- U-Boot keeps its environment in two UBI volumes that the image does not have. U-Boot starts with its built-in
  environment, and `saveenv` fails.
- The ECC may not match between the boot stages. The boot ROM and TF-A choose the NAND's ECC from the chip's ONFI
  parameters or from OTP. U-Boot and Linux use BCH8, unless their device tree sets `nand-ecc-strength`. If the
  chip asks for less than 8 bits, BL2 cannot read what U-Boot wrote. Check this on the first board with U-Boot's
  `nand info` and TF-A's log.

[meta-stm32mp1]: https://github.com/arifbalik/meta-stm32mp1
