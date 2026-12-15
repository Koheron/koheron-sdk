# V1.0 release validation

## Ubuntu 26.04 and Vivado/Vitis 2026.2

On 15 December 2026, the working tree based on `541a1737` selected
Vivado/Vitis 2026.2, Linux 6.18.40 and U-Boot 2026.1. On Ubuntu 26.04.1,
`make check` passed 52 configurations and 175 host tests.
`make info` resolved the default and bundled instruments for all nine presets
with the 2026.2 paths. The SDK Docker builder compiled Linux 6.18.40 for
ALPHA250 (ARM) and KR260 (ARM64), 2026.2 Trusted Firmware-A for KR260 and
2026.1 U-Boot for the original STEMlab 125-14.

Vivado and Vitis reported 2026.2 build 6713330. All nine default board
configurations passed `make doctor TARGET=image`. Vitis 2026.2 generated the
ALPHA250 FFT board tree, FPGA overlay and first-stage bootloader from an
existing Vivado 2025.1 XSA. The bootloader compiled with the SDK Docker builder.

On 16 December, the kernel pin moved to AMD’s `xlnx_rebase_v6.18_LTS_2026.2`
tag at `85261a88dc955839e3dabe5339b3a8d86ec545db`. Both versions report
Linux 6.18.40. The ALPHA250 `zImage` and KR260 `Image` rebuilt successfully.
The KR260 kernel symbol map confirmed the AMD AXI I3C master driver was
linked after the configuration option changed. All 52 configurations and
175 host tests passed again.

U-Boot then moved to AMD’s `xilinx_v2026.2` tag. The SDK verified the
archive checksum and built U-Boot for all nine presets, including the
shared ALPHA bootloader. The upstream Cadence I²C transfer loop matched
the regression fixture. With the release target fixes, `make check`
passed 52 configurations and 178 host tests.

Vivado 2026.2 recognized all five required FPGA parts.
XSim passed six ALPHA250 ADC/DAC BRAM cases and five DMA cases.

The 2026.2 build uses the 2026.1 HSI device-tree generator for both the board
and PL overlay. For the original STEMlab 125-14 LED blinker, a fresh 2026.2
XSA produced the board device tree, PL overlay and first-stage bootloader.
The bitstream passed routed timing with 12.116 ns setup slack and 0.050 ns
hold slack. Bootgen packaged the bootloader, bitstream and U-Boot into
`boot.bin`.

Check routed timing, boot firmware and complete images for the selected
release presets before publishing. Retest first boot,
networking, deployment and acquisition on each selected board. The earlier
timing and image results below cover Vivado/Vitis 2025.1.

## Earlier candidate

The previous candidate was V1 commit `199b8abb`. Since the initial candidate at
`77861da8`, the only source change is the web test dependency update to
`undici` 8.12.3. [Dependency update #905](https://github.com/Koheron/koheron-sdk/pull/905)

The initial checks were run on 23 November 2026 on Ubuntu 24.04 with
Vivado/Vitis 2025.1 and the SDK Docker builders. The release name follows
`V0.24` and the SDK image version is already `1.0`. The Python package uses
`1.0.0`. [Candidate source](https://github.com/Koheron/koheron-sdk/tree/199b8abb1388a41018c113a6877f713ab5e0d3d0)

## Host and simulation checks

| Check | Result |
| --- | --- |
| `make doctor TARGET=check` | Passed |
| `make check` | 52 example configurations and 161 host tests passed |
| `make info` for board image presets | Default and bundled instrument configurations resolved for all nine presets |
| Standalone C++ client suite | Eight ownership and protocol tests passed |
| Server RPC dispatch and locking suite | Passed over local TCP, Unix and WebSocket connections |
| Native management Docker suite | 137 native runtime tests and 19 rootfs tests passed |
| Management web regressions | 57 tests passed |
| `web/tests/run.sh fft` | Shared and FFT browser regressions passed with the locked Node 24 builder dependencies |
| Vivado DPLL multirate frontend | 3,035 bit-exact complex samples passed, including gapped input and reset recovery |

These results are from `77861da8`, which also passed
[GitHub Actions host checks](https://github.com/Koheron/koheron-sdk/actions/runs/39395927559).
For commands, see the [development guide](docs/development.md) and the
[DPLL guide](examples/alpha250/dpll/README.md).

On `199b8abb`, the rebuilt Node 24 builder installed `undici` 8.12.3 from
the updated lockfile. The ALPHA250 FFT and management web assets built, and
all 57 management web tests and the shared and FFT browser suites passed.
The candidate also passed [GitHub Actions host checks](https://github.com/Koheron/koheron-sdk/actions/runs/45158899791).

The same candidate passed `web/tests/run.sh alpha15`, including 17 ALPHA15
signal-analyzer browser tests. Its C++ acquisition regression passed under
AddressSanitizer and UndefinedBehaviorSanitizer. [ALPHA15 signal-analyzer host checks](examples/alpha15/signal-analyzer/README.md#host-checks)

All seven ALPHA250-4 FFT workspace tests passed on `199b8abb`, covering the
four-input and two-engine mapping, control tuple, and selected-pair frequency
grid. [ALPHA250-4 FFT host checks](examples/alpha250-4/fft/README.md#host-checks)

## Image builds

All four configurations passed `make doctor TARGET=image`. The images were
built directly with `make -j8 N_CPUS=8 CFG=… image`. The ALPHA15 and
ALPHA250-4 builds also set `ENFORCE_TIMING=1`. [Direct image builds](os/README.md#direct-image-build)

| Image configuration | FPGA revision | Worst setup slack | Worst hold slack |
| --- | --- | ---: | ---: |
| `examples/alpha15/signal-analyzer/config.mk` | `199b8abb` | +0.167 ns | +0.037 ns |
| `examples/alpha250/fft/config.mk` | `77861da8` | +0.015 ns | +0.001 ns |
| `examples/alpha250-4/fft/config.mk` | `199b8abb` | +0.189 ns | +0.018 ns |
| `examples/red-pitaya/fft/stemlab-125-14.mk` | `77861da8` | +0.691 ns | +0.014 ns |

All four designs passed enforced routed timing. The ALPHA250 and STEMlab
image rebuilds at `199b8abb` reused their routed bitstreams and packaged
rebuilt web assets. Each ZIP contains a manifest for `199b8abb1388` and an
image that matches its embedded SHA-256 checksum. The manifests record the
local documentation edits as a dirty checkout.

The ALPHA15 image contains the signal analyzer. The full `./build.sh alpha15`
preset also bundles `adc-dac-bram` and `adc-dac-dma`. The ALPHA250-4 image
contains FFT, and the full `./build.sh alpha250-4` preset also bundles `adc-bram`.

## Release preparation checks

On 15 December 2026, the working tree based on `199b8abb` included fixes to
hardware test selection, instrument names, host dependencies, deployment
and SD card flashing. `make check` passed all 52 configurations and 170 host
tests. The flash tests used simulated devices. Two concurrent reads of the
ALPHA250 image matched its embedded SHA-256 checksum. The ALPHA15
VCO and Red Pitaya ADC DAC examples passed `make server web`. The eight C++
client tests passed. Mocked connections verified host selection for the
ALPHA250 chirp, Red Pitaya FCLK and cluster scripts, and instrument names
for VCO and ADC DAC.

All nine presets resolved their default and bundled instruments with
`make info`. The four existing image checksums matched their embedded
SHA-256 values. These archives predate the fixes above. The ALPHA250 preset
adds phase-noise-analyzer, adc-dac-bram and adc-dac-dma to FFT. The original
STEMlab preset adds phase-noise-analyzer to FFT. Full preset builds and
physical tests remain open for the release images.

## Physical hardware

Physical boot and instrument tests remain open for this candidate. Earlier
[Red Pitaya runtime measurements](os/api/tests/native-runtime-evidence.md)
apply to their recorded revisions.

The earlier ALPHA15 loopback results came from a draft branch. V1 already
disables zero-copy sends by default, addressing the temporary reply lifetime
issue reported there. The current signal analyzer still needs a hardware
check of its first PSD replies after startup and acquisition across all three
bands. [ALPHA15 loopback record #681](https://github.com/Koheron/koheron-sdk/pull/681),
[Shared zero-copy fix #688](https://github.com/Koheron/koheron-sdk/pull/688)

ALPHA250-4 needs a fresh boot with the updated DDR initialization and live
FFT acquisition on all four inputs across both ADC pairs. The current
candidate's generated DDR configuration and all three first-stage bootloader
DDR register tables matched ALPHA250's.
[DDR preset update #869](https://github.com/Koheron/koheron-sdk/pull/869)

For each board image selected for release, record the image checksum and test
first boot and root partition growth, management status, and the default
instrument's RPC and web interface. On a STEMlab, check Ethernet startup with
the factory MAC address. Record an instrument deployment and the result of
the applicable hardware script on a test board. See the
[deployment and test commands](docs/development.md#deployment-and-logs).

## Tag and artifact scope

- Rebuild with the [pinned Linux update](https://github.com/Koheron/koheron-sdk/pull/902).
  The earlier image checksums apply only to the 2025.1 toolchain builds above.
- Decide which board image presets, if any, to publish with `V1.0`. Use the
  selected tag to build those artifacts so their manifests identify the release
  commit and tag. Record SHA-256 checksums alongside the image archives.

See the [release notes](RELEASE_NOTES.md) for changes and the
[migration guide](MIGRATING.md) for V0 project ports.
