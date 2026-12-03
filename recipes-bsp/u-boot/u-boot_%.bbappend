# U-Boot builds Linux's device trees (dts/upstream): the same as this layer's kernel (kit-device-trees.inc)
require recipes-kernel/linux/kit-device-trees.inc
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk-plus-u-boot.dtsi"
SRC_URI:append:stm32mp157f-dk2 = " file://stm32mp157f-dk2-u-boot.dtsi"
SRC_URI:append:stm32mp157f-ev1 = " file://stm32mp157f-ev1-u-boot.dtsi"
