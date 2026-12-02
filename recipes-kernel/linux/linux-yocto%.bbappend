require stm32mp135f-dk-plus.inc

SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk.cfg"

# the MP15 kits with an Ethernet PHY or a camera; the path is per machine, as in stm32mp135f-dk-plus.inc
FILESEXTRAPATHS:prepend:stm32mp157a-dk1 := "${THISDIR}/files:"
FILESEXTRAPATHS:prepend:stm32mp157c-dk2 := "${THISDIR}/files:"
FILESEXTRAPATHS:prepend:stm32mp157c-ev1 := "${THISDIR}/files:"
SRC_URI:append:stm32mp157a-dk1 = " file://stm32mp157-kits.cfg"
SRC_URI:append:stm32mp157c-dk2 = " file://stm32mp157-kits.cfg"
SRC_URI:append:stm32mp157c-ev1 = " file://stm32mp157-kits.cfg"
