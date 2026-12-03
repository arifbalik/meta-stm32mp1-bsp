# Working with the board

What comes after the first boot of the reference image: connecting to the STM32MP135F-DK, updating it without
removing the SD card, and installing packages from your build.

The examples assume the default build (`dev` option on, so `root` logs in without a password) and the images in
`build/tmp-blacksail/deploy/images/stm32mp135f-dk/` (`tmp-master` on the master branch).

## Connecting

### Serial console

The ST-Link USB port is the console: `/dev/ttyACM0` on Linux, 115200 baud. Use it to find the board's address
(`ip addr`).

### Ethernet and Wi-Fi

ETH1 (`eth0` in Linux) gets an address over DHCP at boot; then `ssh root@<address>`. Wi-Fi needs a one-time setup
on the board, described in the [STM32MP135F-DK documentation](stm32mp135f-dk.md#wi-fi-and-bluetooth).

### USB

The reference image loads `g_ether` at boot, so the board also appears as a USB network adapter on its USB Type-C
port, with `usb0` at 192.168.7.2. Connect that port to your PC, then either:

- give the PC's side an address once (the interface name differs per PC; `ip link` shows it):

  ```bash
  sudo ip addr add 192.168.7.1/24 dev <PC interface>
  ssh root@192.168.7.2
  ```

- or use IPv6 link-local addresses, which need no setup on either side:

  ```bash
  ssh root@fe80::<board address>%<PC interface>
  ```

The board's `usb0` has no default gateway, so it never takes traffic away from Ethernet. `g_ether` picks new
random MAC addresses on every boot, so the link-local address changes too.

## Updating a running board

No extra setup is needed: ssh, the image's opkg and the kit's U-Boot are enough.

| What | How |
|---|---|
| A package | opkg from your build's package feed, see below. |
| Kernel and device tree | `scp zImage stm32mp135f-dk-plus.dtb root@<board>:/boot/`, then reboot; `extlinux.conf` boots them from `/boot`. Kernel modules belong to their kernel build: after a configuration change, install the kernel packages with opkg instead (`kernel-image`, `kernel-devicetree`, `kernel-modules`). |
| Boot chain (TF-A BL2, and the FIP with OP-TEE and U-Boot) | Copy `trusted-firmware-a/fip.bin` and `trusted-firmware-a/tf-a-stm32mp135f-dk-sdmmc.stm32` to the board's `/tmp`, then on the board: `dd if=/tmp/fip.bin of=/dev/disk/by-partlabel/fip bs=1M conv=fsync` and `dd if=/tmp/tf-a-stm32mp135f-dk-sdmmc.stm32 of=/dev/disk/by-partlabel/fsbl1 bs=1M conv=fsync`. |
| The whole card | Stop U-Boot on the console and run `ums 0 mmc 0`. The card appears on the PC as a USB disk through the kit's USB Type-C port, and `sudo bmaptool copy <image>.wic /dev/sdX` writes it. Ctrl-C in U-Boot ends it. |

When updating the boot chain:

- Leave `fsbl2` alone. The boot ROM falls back to it when the image in `fsbl1` is damaged.
- There is only one `fip`. U-Boot is inside it, so a FIP that does not boot takes `ums` with it. Replace the
  FIP with a card reader, or over USB with dfu-util: the boot ROM loads TF-A's USB BL2, and the flash layout
  rewrites the card. meta-stm32mp1's
  [USB programming](https://github.com/arifbalik/meta-stm32mp1/blob/blacksail/docs/programming.md) page has the
  steps.

A whole root file system can also go over ssh, into a spare partition (`dd` of the image's root partition), which
needs a card that has one.

U-Boot can also boot from the network (`dhcp`, `tftpboot`, `pxe`) and the kernel supports an NFS root, for running
straight from the PC. That needs a TFTP and an NFS server and is not set up here.

## Installing packages from your build (opkg)

1. Build the package and the feed index:

   ```bash
   kas-container shell meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml -c 'bitbake <recipe> && bitbake package-index'
   ```

2. Serve the feed from your PC:

   ```bash
   cd build/tmp-blacksail/deploy/ipk && python3 -m http.server 8000
   ```

3. On the board, create `/etc/opkg/pc-feed.conf` with one line per architecture:

   ```
   src/gz all http://<PC address>:8000/all
   src/gz cortexa7t2hf-neon-vfpv4 http://<PC address>:8000/cortexa7t2hf-neon-vfpv4
   src/gz stm32mp135f_dk http://<PC address>:8000/stm32mp135f_dk
   ```

4. Install:

   ```bash
   opkg update && opkg install <package>
   ```

Without a PR server, a rebuilt package keeps its version number: use `opkg install --force-reinstall <package>`.

## Developing kernel patches

Run `devtool modify linux-yocto` in `kas-container shell meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml`, or
cross-compile outside Yocto and copy `zImage` and the device tree into the card's `/boot`. Leave the `dev`
option's `rm_work` out while you use `devtool`.

kas writes `bblayers.conf` anew at every start, which drops devtool's workspace layer. In a new shell, run a
`devtool` command such as `devtool status` before `bitbake`, so that devtool adds the layer back. `kas-container
build` does not use the workspace.
