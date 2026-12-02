# This layer's Linux device tree for the STM32MP135F-DK. The kernel builds it and so does U-Boot (dts/upstream),
# whose bbappend requires this file too.
# The path is for this machine only: the directory holds a kernel fragment, and kernel-yocto checksums every
# directory of the search path that does (an unscoped path changes the kernel's signatures for all machines).
FILESEXTRAPATHS:prepend:stm32mp135f-dk := "${THISDIR}/files:"
SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk-plus.dts"
