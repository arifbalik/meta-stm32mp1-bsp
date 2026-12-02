# OE-core's /etc/network/interfaces for the kit's network ports:
# - Wi-Fi (wlan0, Murata 1DX): OE-core names the wext driver, which the kernel (multi_v7_defconfig) does not have;
#   wpa_supplicant uses nl80211
# - USB-C device port: with g_ether in KERNEL_MODULE_AUTOLOAD (the image's choice) the USB gadget network usb0
#   (OE-core's 192.168.7.2) comes up at boot too, without OE-core's gateway 192.168.7.1: its default route (metric 0,
#   kept while the link is down) would win over the Ethernet's from DHCP
do_install:append:stm32mp135f-dk() {
	sed -i 's/wpa-driver wext/wpa-driver nl80211/' ${D}${sysconfdir}/network/interfaces
	if ${@bb.utils.contains('KERNEL_MODULE_AUTOLOAD', 'g_ether', 'true', 'false', d)}; then
		sed -i 's/^iface usb0/auto usb0\n&/; /gateway 192.168.7.1/d' ${D}${sysconfdir}/network/interfaces
	fi
}
