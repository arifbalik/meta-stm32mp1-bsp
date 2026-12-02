# U-Boot builds Linux's device tree (dts/upstream): the same stm32mp135f-dk-plus.dts as this layer's kernel
require recipes-kernel/linux/stm32mp135f-dk-plus.inc
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk-plus-u-boot.dtsi"
