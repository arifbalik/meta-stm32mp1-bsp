# STM32MP135F-DK

This page describes what this layer adds for the STM32MP135F Discovery kit, and how to use the kit's hardware on a
running board.

## Device trees

TF-A builds upstream's `stm32mp135f-dk.dts` unchanged. OP-TEE, U-Boot and Linux build this layer's
`stm32mp135f-dk-plus.dts`, which includes upstream's tree and adds what the kit needs. The whole difference to
upstream is in three files:

| Stage | File |
|---|---|
| OP-TEE | `recipes-security/optee/files/stm32mp135f-dk-plus.dts` |
| Linux and U-Boot | `recipes-kernel/linux/files/stm32mp135f-dk-plus.dts` |
| U-Boot only | `recipes-bsp/u-boot/files/stm32mp135f-dk-plus-u-boot.dtsi` |

### What the OP-TEE tree adds

- The PMIC switch `v3v3_sw` is on from boot. It powers the second Ethernet PHY.
- PD7 is not secure. The pin is MCO1, the camera bridge's clock.

### What the Linux tree adds

- The second Ethernet port (`ethernet2`).
- Reset timings for the ETH1 PHY.
- The CPU thermal sensor (`dts`).
- CPU frequency scaling, through OP-TEE's SCMI performance domain (`scmi_perf`).
- ST's thermal trips for the F part: at 90 °C the CPU is held at 900 MHz, and at 100 °C the system shuts down.
- The PWM backlight (TIM1_CH3N).
- `gpio-keys` turned off. PA13 is both button B2 and LED LD4, and the LED stays, as in ST's tree.
- The Wi-Fi nvram name (`brcm,board-type`).
- The MCO1 pin (PD7) for the camera bridge.
- OP-TEE's watchdog (`arm,smc-wdt`), which Linux 6.18's tree lacks.

Most of these additions come from ST's v6.18-stm32mp tree. The Wi-Fi nvram name, the MCO1 pin and turning
`gpio-keys` off are this layer's own. They are written in upstream style, so they are candidates for upstream's
`stm32mp135f-dk.dts`.

U-Boot builds the same tree. Its `.dtsi` adds upstream's U-Boot additions for the kit and keeps the user buttons.

### What was not taken from ST's tree

- The wake-up button, which needs ST's OP-TEE interrupt notifier.
- `phy-supply` on the Ethernet MAC, which is not in the upstream binding. `v3v3_sw` is kept on instead.
- The CPU idle power domain (`cpu0_pd`), which needs OP-TEE's low-power modes.
- Reboot modes in the TAMP backup registers, for rebooting into U-Boot's programmer or UMS mode. ST's NVMEM driver
  is not upstream, and upstream's TAMP binding allows no `syscon-reboot-mode` child.

### How the files reach each stage

OP-TEE does not know the name `stm32mp135f-dk-plus`, and it would take the DRAM size from upstream's name. So
`recipes-security/optee/optee-os%.bbappend` sets the size itself (`CFG_DRAM_SIZE=0x20000000`, 512 MB). The
bbappend's name matches both `optee-os` and `optee-os-tadevkit`, which build the same OP-TEE.

The Linux tree reaches U-Boot through `recipes-kernel/linux/stm32mp135f-dk-plus.inc`, which both the kernel's and
U-Boot's bbappends require.

## CPU frequency and temperature

OP-TEE offers 650 and 900 MHz as sustained levels and 1 GHz as a boost level. `scmi-cpufreq` therefore scales
between 650 and 900 MHz, and lists 1 GHz only in `scaling_boost_frequencies`.

```bash
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver        # scmi
cat /sys/class/thermal/thermal_zone0/trip_point_*_temp          # 90000, 100000
echo 1 > /sys/devices/system/cpu/cpufreq/boost                  # allow 1 GHz until the next boot
```

## U-Boot

U-Boot has Ethernet on both ports. The MAC driver comes from [meta-stm32mp1]'s `stm32mp13.cfg`, and the PHYs
(LAN8742A) run on the generic PHY driver. `stm32mp13_defconfig` sets `CONFIG_DISTRO_DEFAULTS`, which brings `dhcp`,
`ping`, `tftpboot` and `pxe`.

## Kernel

The kernel gets `recipes-kernel/linux/files/stm32mp135f-dk.cfg` on top of [meta-stm32mp1]'s `stm32mp1.cfg` and
`stm32mp13.cfg`. The fragment adds four things:

- The I/O expander, built in. It holds the Ethernet PHY resets, so Ethernet comes up early.
- The touchscreen driver (Goodix GT911), built in.
- The drivers for the camera's sensor (GC2145) and CSI-2 bridge (MIPID02), as modules.
- The driver for OP-TEE's watchdog (`CONFIG_ARM_SMC_WATCHDOG`).

`multi_v7_defconfig` has the I/O expander driver as a module and lacks the other three.

The watchdog driver is needed because TF-A's BL2 starts IWDG1, which TF-A's device tree enables, and OP-TEE then
owns it. U-Boot and Linux only feed it, through OP-TEE's `arm,smc-wdt` interface. The kit's Linux device tree
enables that interface as `arm_wdt`. Without the driver, OP-TEE panics with `Watchdog` about 30 s into boot.
Linux 6.18's tree lacks the node, so this layer's tree declares it.

## Camera

The GC2145 sensor feeds the MIPID02 bridge (CSI-2 to parallel), which feeds DCMIPP. The capture device is
`/dev/video0`.

### The bridge's clock

The bridge's 24 MHz clock comes from the MCO1 pin (PD7). OP-TEE turns MCO1 on, but upstream's OP-TEE device tree
makes PD7 secure and nothing muxes it, so the bridge gets no clock. This layer's OP-TEE device tree gives the pin
to Linux, and its Linux device tree muxes it for the bridge.

### Set the bridge's format after every boot

The sensor sends RGB565 at 640x480, but the bridge's pads start as Bayer (`SBGGR8_1X8`). Streaming fails with
`-EPIPE` until the bridge's input format is set. This layer leaves that to the image.

Run this once after every boot, before streaming:

```bash
media-ctl -d /dev/media0 -V "'st-mipid02 1-0014':0[fmt:RGB565_1X16/640x480 field:none]"
```

`media-ctl` is in meta-oe's `v4l-utils`, and `media-ctl -p` shows the graph.

The bridge's output pad follows as `RGB565_2X8_LE`, which is DCMIPP's default, so nothing else needs setting.

`field:none` matters on Linux 6.18 and 7.2. Without it, `media-ctl` sends the field as "any" and the bridge driver
keeps it. That does not match the sensor's "none", so streaming still fails with `-EPIPE`.

### Show the camera on the display

The image needs these GStreamer elements:

- `v4l2src`, from plugins-good.
- `videoconvert` or `videoconvertscale`, from plugins-base.
- A sink from plugins-bad: `waylandsink` with weston, or `kmssink` (the `kms` PACKAGECONFIG) without it.

With weston, at about 27 fps:

```bash
gst-launch-1.0 v4l2src device=/dev/video0 ! video/x-raw,width=640,height=480 ! videoconvert ! waylandsink fullscreen=true
```

The caps are needed. Without them, `v4l2src` asks DCMIPP for its largest size (4096x2160), which fails.

Without weston, `kmssink` draws on the LTDC directly, also at about 27 fps. `videoconvertscale` scales the picture
to the 480x272 panel at the camera's aspect ratio. `format=RGB16` is there because the bridge sends RGB565:

```bash
gst-launch-1.0 v4l2src device=/dev/video0 ! video/x-raw,format=RGB16,width=640,height=480 ! \
  videoconvertscale method=nearest-neighbour ! video/x-raw,width=362,height=272 ! kmssink
```

## Wi-Fi and Bluetooth

The kit has a Murata 1DX module, built on the Cypress CYW4343W, which `brcmfmac` knows as the 43430. The machine
installs its firmware, `linux-firmware-bcm43430`.

The Linux device tree sets `brcm,board-type = "MUR1DX"` on the Wi-Fi node. `brcmfmac` then loads linux-firmware's
Murata 1DX nvram (`brcm/brcmfmac43430-sdio.MUR1DX.txt`) instead of asking for one named after the board.

Bluetooth runs without its patch file, `brcm/BCM43430A1.hcd`, which is not in linux-firmware.

### WPA2 workaround

The module's firmware (7.45.98) fails the WPA2 handshake that wpa_supplicant 2.11 and later offloads to it. Wi-Fi
then reconnects every 10 to 40 s.

The machine therefore sets `brcmfmac feature_disable=0x82000`, which turns off the 4-way handshake (FWSUP) and
SAE offload. The option ends up in `/etc/modprobe.d/brcmfmac.conf`, through `KERNEL_MODULE_PROBECONF`. With
systemd, the file is in `/usr/lib/modprobe.d/` instead.

## Networking with sysvinit

`recipes-core/init-ifupdown/init-ifupdown_%.bbappend` fits OpenEmbedded-Core's `/etc/network/interfaces` to the
kit. It changes two things:

- `wlan0` uses the nl80211 driver. OpenEmbedded-Core names wext, which the kernel does not have.
- `usb0`, the USB gadget network on the USB-C port, comes up at boot as 192.168.7.2 when the image loads `g_ether`
  at boot (`KERNEL_MODULE_AUTOLOAD`). It comes up without OpenEmbedded-Core's `gateway 192.168.7.1`. That
  gateway's default route would win over Ethernet's, even with nothing plugged into the USB-C port.

With that file, ETH1 (`eth0`) comes up with DHCP at boot, and wpa-supplicant's ifupdown hook starts
wpa_supplicant for a Wi-Fi stanza.

With systemd, the file is not in the image, and systemd-networkd configures the network instead.

### Wi-Fi at boot

Wi-Fi at boot needs two more things: a network, which is never in the image, and `auto` on the `wlan0` stanza.
The image does not set `auto`, because without a network it would only make every boot wait for DHCP.

Set both on the board, once:

```bash
wpa_passphrase <ssid> <passphrase> >> /etc/wpa_supplicant.conf
sed -i 's/^iface wlan0/auto wlan0\n&/' /etc/network/interfaces
ifup wlan0
```

## Boot

The kit boots from its microSD slot (`stm32mp1-sdcard.wks.in`). Set the boot switches to SD card, as described in
the kit's user manual (UM2993). The console is on the ST-Link USB port at 115200 baud.

The card can also be written from a PC without a card reader. Set the boot switches to USB, connect the PC to
the USB-C port and follow [meta-stm32mp1]'s
[programming documentation](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/programming.md) with
`flashlayout-sdmmc.tsv`.

[meta-stm32mp1]: https://github.com/arifbalik/meta-stm32mp1
