# Contributing

Thank you for helping. Bug reports, test results from other boards, documentation fixes and patches are all
welcome.

## Reporting a problem

Email the maintainer, arifbalik <arifbalik@outlook.com>, with:

- the board and `MACHINE`,
- the branch and commit of this layer, and the options you enabled in the kas file,
- what you did, what you expected and what happened, with the relevant part of the build log or the serial
  console output.

Security issues are different: please follow [SECURITY.md](SECURITY.md) instead.

## Sending patches

Patches go by email, against the `blacksail` branch, following the Yocto Project's
[patch guidelines](https://docs.yoctoproject.org/contributor-guide/submit-changes.html):

```bash
git send-email --to="arifbalik <arifbalik@outlook.com>" --subject-prefix="meta-stm32mp1-bsp][PATCH" -1
```

Build on `blacksail`. `master` follows the upstream master branches for development and can stop parsing when
upstream changes, until the layers catch up.

A change to the SoC support (the boot chain, the kernel fragment, the image layouts) belongs to
[meta-stm32mp1](https://github.com/arifbalik/meta-stm32mp1), a repository of its own, with the subject prefix
`[meta-stm32mp1][PATCH]`.

A good commit message says what changes and why, in a short subject line followed by a body. If the change was
tested on hardware, say on which board and with which configuration.

## Before you send

- Build the reference image: `kas-container build meta-stm32mp1-bsp/kas/stm32mp135f-dk.yml`.
- Run `yocto-check-layer` on this layer. It skips layers that are already in the build, so run it from a plain
  `oe-init-build-env` directory with meta-stm32mp1, meta-arm and meta-arm-toolchain given as `--dependency`.
- Update the documentation that describes what you changed.

## How the layers are built

A few principles keep the layers easy to maintain and close to upstream. Please keep to them, or explain in your
patch why a change cannot:

- Upstream sources only. No vendor layers, no vendor forks. A fix belongs upstream first, and the layers carry
  only what upstream does not have yet (and say so).
- No recipes of our own. The layers contain bbappends, configuration, config fragments and device trees.
- Upstream defaults. Change a default only when the hardware needs it. Product choices (packages, the init
  system, security policy) belong in the image configuration, here the kas file, not in a layer.
- Self-contained layers. No `../` paths, and no references to files outside the layer.
- SoC and boards apart. What every STM32MP1 board needs goes into meta-stm32mp1, and what one board needs goes
  into its board layer.

## License

By contributing you agree that your contribution is licensed under the MIT license of this layer, or the license
of the file you change.
