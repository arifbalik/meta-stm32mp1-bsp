# Common to ST's STM32MP1 kits: every one boots from its microSD slot (boot switches, see the kit's user manual),
# and from USB to program it from a PC (meta-stm32mp1's docs/programming.md)
MACHINE_FEATURES = "serial usbhost usbgadget ext2 vfat rtc"

STM32MP_BOOT_DEVICES ?= "SDMMC USB_PROGRAMMER"
IMAGE_FSTYPES ?= "wic wic.bmap"
WKS_FILE ?= "stm32mp1-sdcard.wks.in"

# TF-A builds the kit's upstream device tree, which it has for every kit here. A kit whose tree another stage lacks
# sets STM32MP_DT or a stage's own variable before the require (stm32mp135f-dk.conf, stm32mp157f-ev1.conf)
STM32MP_TFA_DT ?= "${MACHINE}"
