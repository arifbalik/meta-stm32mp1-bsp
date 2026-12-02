# OP-TEE changes for ST's kits, for optee-os and optee-os-tadevkit (the name matches both: the same OP-TEE)
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:stm32mp135f-dk = " file://stm32mp135f-dk-plus.dts"
# what OP-TEE takes from the device tree name for the boards it knows: 512 MB DDR
EXTRA_OEMAKE:append:stm32mp135f-dk = " CFG_DRAM_SIZE=0x20000000"
