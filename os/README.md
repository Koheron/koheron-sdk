# OS images

## Building and flashing

On Ubuntu 26.04, `make setup` installs `qemu-user-binfmt`. Docker uses the
host's ARM executable handlers when a command in the target filesystem
starts another program. If a build reports an `Exec format error` for
`/usr/bin/chmod`, check that `qemu-arm` and `qemu-aarch64` are enabled under
`/proc/sys/fs/binfmt_misc/`.

Build a board image from the SDK root:

```sh
./build.sh alpha250
```

The board preset in `boards/alpha250/build_image.conf` selects FFT as the
default instrument and adds the other ALPHA250 instruments. Run
`./build.sh --list` for other boards.

### Direct image build

To build an image containing only one instrument:

```sh
make -j CFG=examples/alpha250/fft/config.mk image
```

The release ZIP, `tmp/examples/alpha250/fft/alpha250-fft.zip`, contains the
bootable `.img`. Use [instrument deployment](../docs/development.md#deployment-and-logs)
for subsequent instrument changes; rebuild the image when its OS, boot files,
board support or default instruments change.

### Flashing an existing image

```sh
make doctor TARGET=flash
sudo --preserve-env=PATH make CFG=examples/alpha250/fft/config.mk FLASH_DEVICE=/dev/sdX flash
```

Replace `/dev/sdX` with the SD card's whole-disk device. Flashing erases the
card. `flash` writes the existing release ZIP. Use `FLASH_DEVICES=/dev/sdb,/dev/sdc`
for multiple cards. Set only one of `FLASH_DEVICE` and `FLASH_DEVICES`.
Omitting both selects all matching removable readers automatically.

## Settings

The default image uses Ubuntu Base 26.04.1, Xilinx Linux 6.18.40, U-Boot
2026.2, and Vivado/Vitis 2026.2. The kernel is pinned to commit
`85261a88dc955839e3dabe5339b3a8d86ec545db` from
`xlnx_rebase_v6.18_LTS_2026.2`, with a verified source archive.
`LINUX_VERSION` accepts a Git commit or tag with a matching entry in
`os/source-checksums.sha256`. The numeric overrides `2025.1` and `2026.1` select
the original release tags. For example, `LINUX_VERSION=2026.1` selects
`xilinx-v2026.1` (Linux 6.18.0). Omit the override for Linux 6.18.40.
Select other boot/tool releases with `UBOOT_VERSION` or `VIVADO_VERSION`.
Set `PASSWORD` and `TIMEZONE` in the environment to override the image defaults.

For 2026.2 the SDK selects the 2026.1 HSI device-tree generator and its
2026.1 kernel setting for both the board tree and FPGA overlay. This is the
last tagged release of `device-tree-xlnx`. ZynqMP uses 2026.2 Trusted Firmware-A.
See [validation](../VALIDATION.md) for the remaining boot and timing checks.

FTDI USB serial ports use a 1 ms receive latency timer by default, applied at
boot and on connection by `/etc/udev/rules.d/99-koheron-ftdi.rules` when the
device supports it. Rebuild the OS image to include this default.

Boards can set `FSBL_STDIO` and `PMU_STDIO` to a native UART peripheral name
to select each standalone BSP's standard input/output. Empty values retain
the vendor defaults. `PMU_CFLAGS` adds application compiler flags, for example
to select a vendor board configuration. PMU generation and native Vitis
compilation are separate steps; changing its console or flags regenerates
the application and discards cached objects.

`ATF_CONSOLE` selects the native ZynqMP Trusted Firmware console, defaulting
to `cadence` (UART0). Select `cadence1` for UART1. Changing it invalidates
cached Trusted Firmware objects.

The [board management guide](api/README.md) covers the API and web interface.
