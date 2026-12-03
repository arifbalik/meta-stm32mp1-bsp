# Security policy

This policy covers this layer and its kas configuration in `kas/`.

## Reporting a vulnerability

Please report vulnerabilities privately, by email to the maintainer: arifbalik <arifbalik@outlook.com>.

Include:

- a description of the issue and its impact,
- the affected files and branch (or commit),
- how to reproduce it.

Do not open a public issue or send a public patch before the maintainer has answered.

## Supported versions

Fixes go to the current stable branch, `blacksail` (Yocto Project 6.1). `master` follows the upstream master
branches for development and is not a supported version.

## Vulnerabilities elsewhere

A vulnerability in the SoC support (the boot chain, the kernel configuration, the image layouts) belongs to
[meta-stm32mp1](https://github.com/arifbalik/meta-stm32mp1). Its SECURITY.md says how to report it, to the same
maintainer.

This layer builds upstream sources. Report a vulnerability in one of them to that project, following its own
security policy:

| Component | Project |
|---|---|
| TF-A | https://www.trustedfirmware.org/projects/tf-a |
| OP-TEE | https://github.com/OP-TEE/optee_os |
| U-Boot | https://source.denx.de/u-boot/u-boot |
| Linux | https://www.kernel.org (security@kernel.org) |
| OpenEmbedded-Core, bitbake | https://www.openembedded.org |
| meta-arm | https://git.yoctoproject.org/meta-arm |

If the issue comes from how this layer configures a component (for example a build flag or a device tree),
report it here.

## Security-relevant defaults

The kas configuration's default build is a development build: `root` logs in without a password, on the console
and over ssh. Never ship it. Switch the `dev` option off for a product (see the README).

The layers keep upstream's defaults, including some a product should review: OP-TEE can write OTP fuses, and
it has its embedded tests enabled and, on the STM32MP13, the core's debug checks. meta-stm32mp1's security
documentation lists them and explains how to change them.
