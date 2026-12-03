# flash layouts for the evaluation board's Quad-SPI NOR and NAND (meta-stm32mp1's docs/programming.md)
FILESEXTRAPATHS:prepend:stm32mp157f-ev1 := "${THISDIR}/files:"
SRC_URI:append:stm32mp157f-ev1 = " file://flashlayout-spi_nor.tsv file://flashlayout-raw_nand.tsv"
