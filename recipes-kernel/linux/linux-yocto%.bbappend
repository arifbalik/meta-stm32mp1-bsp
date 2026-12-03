require kit-device-trees.inc

SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk.cfg"

# the STM32MP157F kits; the path is per machine, as in kit-device-trees.inc
FILESEXTRAPATHS:prepend:stm32mp157f-dk2 := "${THISDIR}/files:"
SRC_URI:append:stm32mp157f-dk2 = " file://stm32mp157-kits.cfg"
SRC_URI:append:stm32mp157f-ev1 = " file://stm32mp157-kits.cfg"
