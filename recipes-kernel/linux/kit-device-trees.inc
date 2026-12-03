# This layer's Linux device trees, for the kits that upstream Linux has no complete tree for. The kernel builds them
# and so does U-Boot (dts/upstream), whose bbappend requires this file too.
# The path is per machine: the directory holds kernel fragments, and kernel-yocto checksums every directory of the
# search path that does (an unscoped path changes the kernel's signatures for all machines).
FILESEXTRAPATHS:prepend:stm32mp135f-dk := "${THISDIR}/files:"
FILESEXTRAPATHS:prepend:stm32mp157f-ev1 := "${THISDIR}/files:"
SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk-plus.dts"
SRC_URI:append:stm32mp157f-ev1 = " file://stm32mp157f-ev1.dts"
