# The reference image

What `kas/stm32mp135f-dk.yml` builds for the STM32MP135F-DK, and why. Everything here is a product choice made
in the kas configuration, not in the layers, which stay neutral.

## Base

| | |
|---|---|
| Release | The branch's: Yocto Project 6.1 "blacksail" stable branches (fixes only) pinned to tested commits, or the head of `master` |
| Distro | OpenEmbedded-Core's `nodistro`: no distro layer, every distro choice is in the kas file |
| Layers | meta-stm32mp1 and this layer; meta-arm; meta-oe and meta-networking (with its dependency meta-python) for the packages below |
| Machine and image | `stm32mp135f-dk`, `core-image-full-cmdline` |
| Kernel | linux-yocto, the release's default version (7.2 on blacksail) |
| Init system | sysvinit (OpenEmbedded-Core's default would be systemd; the `init-systemd` option switches to it) |
| Packages | ipk, so opkg can install from your build |
| Build directory | `build/tmp-<branch>`: `tmp-blacksail` or `tmp-master` |

`core-image-weston`, for a desktop on the display, also needs `DISTRO_FEATURES:append = " pam"` with the
`init-systemd` option.

### What is in every image

- `packagegroup-base-extended`: the machine's features as packages, among them the kernel modules, the Wi-Fi and
  Bluetooth tools and the Wi-Fi firmware.
- `resize2fs`, to grow the root file system on the board after enlarging its partition.
- `fw_printenv` and `fw_setenv` for U-Boot's environment (`libubootenv-bin`, with `u-boot-env` for
  `/etc/fw_env.config`).

### What is left out

`DISTRO_FEATURES:remove = "nfs 3g nfc"`: OpenEmbedded-Core's default `nfs` feature puts nfs-utils, an NFS server,
in the image, which the kernel has no server for. `3g` and `nfc` add ofono and neard, for a modem and an NFC
reader the kit does not have.

## Networking

- A firewall: linux-yocto's `netfilter` and `nf_tables` kernel features, and `nftables`.
- `chrony` keeps the clock (and the RTC) in sync over NTP. `chronyc tracking` shows its state.
- `g_ether` is loaded at boot, so the board appears as a USB network adapter on the USB-C port,
  with `usb0` at 192.168.7.2.
- With sysvinit, the interfaces are set up by OpenEmbedded-Core's `/etc/network/interfaces` as it is (adapted
  by this layer), with the kernel's names: `eth0` is ETH1 and comes up with DHCP, `eth1` is ETH2, and `wlan0`.
  For ETH2 at boot, add `auto eth1` there.

The `pni-names` distro feature (predictable interface names) is not used: with sysvinit, eudev would name the
interfaces after their MAC addresses (`enx10e77ae34be5`), which no shared configuration can match.

Wi-Fi needs a network name and passphrase, which are never in the image. The
[STM32MP135F-DK documentation](stm32mp135f-dk.md#wi-fi-and-bluetooth) shows the three commands to set it up
on the board.

## Security

### OP-TEE trusted applications

`optee-os-ta` installs OP-TEE's trusted applications (PKCS#11 and others) in `/lib/optee_armtz`.

### Kernel trusted keys

Kernel trusted keys are sealed by OP-TEE:

- OP-TEE's `trusted_keys` application is built into OP-TEE as an early TA (`CFG_IN_TREE_EARLY_TAS`). Linux finds a
  TA only when OP-TEE lists it on the TEE bus, and OP-TEE lists only its early TAs and some of its pseudo TAs,
  so the copy in `/lib/optee_armtz` is never used.
- The `trusted` module is loaded with `source=tee` (`KERNEL_MODULE_PROBECONF`); with the firmware TPM present it
  would otherwise pick the TPM.
- `encrypted_keys` is loaded at boot, for keys wrapped by a trusted key.

On the board:

```bash
keyctl add trusted kmk "new 32" @u
keyctl add encrypted evm "new trusted:kmk 32" @u
```

### Firmware TPM

- `optee-ftpm` in `MACHINE_FEATURES`: meta-arm's OP-TEE bbappend builds Microsoft's TPM 2.0 reference
  implementation into OP-TEE as an early TA.
- `COMPATIBLE_MACHINE:pn-optee-ftpm`, because meta-arm's recipe builds only for meta-arm's QEMU and generic Arm
  machines.
- `optee-client` in the image: `tee-supplicant` keeps the TPM's state in `/var/lib/tee`.

Linux's driver is in meta-stm32mp1's kernel fragment.

The firmware TPM is built for the STM32MP13 only. On the STM32MP15, OP-TEE runs paged from the SoC's internal RAM,
and with the TPM built in it no longer fits: the link stops with "Too few free pages to initialize paging". The
STM32MP15 kits get the rest of these settings and the trusted keys TA, which fits.

On the board:

```bash
ls /dev/tpm0 /dev/tpmrm0
cat /sys/class/tpm/tpm0/pcr-sha256/0
```

### Watchdog

The watchdog daemon (`watchdog`) feeds OP-TEE's watchdog every second with a 32 s timeout (`WATCHDOG_TIMEOUT`),
so a hang in userspace resets the board. With the `init-systemd` option, systemd feeds it instead
(`RuntimeWatchdogSec=32`) and the daemon is left out.

## Display and console

The kernel command line has `console=tty0` after the serial console (`UBOOT_EXTLINUX_CONSOLE`). The kernel log
appears on the display from about 4.5 s, when the display driver takes over, and the display ends at a login on
`tty1`. The kernel makes the last `console=` its `/dev/console`, so the init scripts' output goes to the display.
The serial login stays on the serial port, where getty runs on `ttySTM0`.

## Camera

The GStreamer plugins to show the camera: `v4l2src`, `videoconvert`, `waylandsink` for weston, and `kmssink`
(plugins-bad's `kms` PACKAGECONFIG) without it. `media-ctl` (from meta-oe's `v4l-utils`) sets the camera bridge's
format after boot. The [STM32MP135F-DK documentation](stm32mp135f-dk.md#camera) has the command and example
pipelines.

## Development tools

The `dev` option adds bring-up tools (`i2c-tools`, `evtest`, `libgpiod-tools`, `memtester`, `tcpdump`), and
`keyutils` and `cryptsetup` for trusted keys and dm-crypt. It also enables OpenEmbedded-Core's
`core/yocto/root-login-with-empty-password` fragment (without it, root cannot log in at all) and the
`tools-debug` image feature.

## Init system

sysvinit is the default. The `init-systemd` option selects systemd (`INIT_MANAGER`). It is not called `systemd`
because that is also a package name: as an override, the package's own variables (`RDEPENDS:systemd`, ...)
would apply to every recipe.

With systemd:

- systemd-networkd configures the network. OpenEmbedded-Core's `80-wired.network` runs DHCP on every Ethernet
  interface, including `usb0`, so `usb0` has no 192.168.7.2: reach the board over its IPv6 link-local address
  instead (`ssh root@fe80::...%<PC interface>`).
- Wi-Fi needs `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf` (read by `wpa_supplicant@.service`), a
  `.network` file for `wlan0` with `DHCP=yes`, and `systemctl enable --now wpa_supplicant@wlan0`.
- systemd feeds the watchdog (`RuntimeWatchdogSec=32`), and the watchdog daemon is not installed.
- This layer's init-ifupdown bbappend has nothing to change, since `/etc/network/interfaces` is not in the
  image.

## SBOM and CVE options

### `spdx`

OpenEmbedded-Core writes an SPDX 3.0.1 SBOM for every build (`create-spdx` is a default class). The `spdx` option
makes it record everything it can:

- every source file, and which of them were compiled (`SPDX_INCLUDE_COMPILED_SOURCES`). OpenEmbedded-Core finds
  that out from the debug information, which the kernel already has from `multi_v7_defconfig`
  (`CONFIG_DEBUG_KERNEL`, `CONFIG_DEBUG_INFO`). The option also adds linux-yocto's
  `features/debug/debug-kernel.scc`, which sets both;
- all known CVEs with their status, including those fixed upstream (`SPDX_INCLUDE_VEX = "all"`);
- every recipe's bitbake variables, the kernel `.config`, each PACKAGECONFIG choice;
- the bitbake invocation and timestamps, as indented JSON.

The result is large, slower to build, and no longer reproducible (because of the variables, invocation and
timestamps). `SPDX_INCLUDE_COMPILED_SOURCES` changes the packaging tasks as well, so a build directory that
already holds the default image packages its recipes again and needs more than 15 GB more disk.

The image SBOM is `<image>-<machine>.rootfs.spdx.json` next to the image; every recipe's documents are in
`build/tmp-<branch>/deploy/spdx/3.0.1/`. (SPDX 3.1 is still a release candidate; OpenEmbedded-Core writes 3.0.1
only.)

### `cve`

OpenEmbedded-Core's `core/yocto/sbom-cve-check` fragment checks the image SBOM against current cvelistV5 and NVD
data. The first run clones about 8 GB into `build/downloads/`, and their git servers fail now and then at parse
time: just run it again. The reports are next to the image: `*.sbom-cve-check.yocto.json` and
`*.sbom-cve-check.spdx.json`.

## Why options are overrides

An option is a distro override (`DISTROOVERRIDES`), and each option's settings are scoped to it, so a single line
switches everything an option needs. The release cannot be such a switch: it changes the branches of the
checkouts, and kas reads those only from the files (it expands no variables in `branch` or `commit`), so each
release has its kas file on a branch of this layer.
