# V1.0 release validation

## Ubuntu 26.04 and Vivado/Vitis 2026.2

The 15–16 December 2026 builds used Ubuntu 26.04.1, Vivado/Vitis 2026.2
build 6713330 and the SDK Docker builders. The image table identifies each
source revision. These are development images built before tagging V1.0.

### Build and simulation checks

- `make check` passed 52 configurations and 179 host tests.
  Of 35 root filesystem tests, 33 passed and two were skipped.
  `make doctor TARGET=image` passed all nine default configurations.
- Built Linux 6.18.40 for ARM and ARM64 from AMD's
  `xlnx_rebase_v6.18_LTS_2026.2` at `85261a88dc955839e3dabe5339b3a8d86ec545db`.
  The KR260 kernel symbol map included the AMD AXI I3C master driver.
- Built U-Boot from `xilinx_v2026.2` for all nine presets and 2026.2 Trusted
  Firmware-A for KR260. The Cadence I²C transfer loop matched the regression
  fixture. The board and PL device trees still use the 2026.1 HSI generator.
- XSim passed 12 FFT accumulator profiles with Floating-Point 7.2, including
  stalls and 8192-bin frames, both Red Pitaya phase-noise prefilter widths,
  six ALPHA250 BRAM cases and five ALPHA250 DMA cases.

Vivado 2026.2 also exported the standalone accumulator IP for
`xc7z020clg400-2`. The archive passed `unzip -t`.

A follow-up run on Ubuntu 24.04 passed 52 configurations and 186 host tests,
including offline recovery of a virtual environment with a broken Python
link. The KR260 Docker build switched TF-A from 2026.1 to 2026.2 and back
to 2026.1. Each shared `bl31.elf` matched the selected release's build output.
Repeating the final build reused the ELF.

An isolated parallel overlay build with test ZIPs kept the project's default
instrument when the board cache contained an older copy. Reordering the
selection reused the tar archive. Replacing or removing an extra instrument
rebuilt it with the expected contents.

An isolated ALPHA250 FFT `make os` run skipped boot files and the instrument
ZIP to exercise the management targets. It built the three ARM binaries and
dashboard from cached web dependencies and reused the outputs on a second run.
In a temporary Git repository, the image manifest and board release file
reported `none` for an untagged commit and picked up its tag on the next build.

Using existing hardware exports and Vivado/Vitis 2025.1, changing
`BOOT_MEDIUM` from `mmcblk0` to `mmcblk1` regenerated the ALPHA250 FFT
device tree. The compiled DTB contained `root=/dev/mmcblk1p2`. Switching
`VITIS_PATH` to another path to the same installation rebuilt KR260 PMU
firmware. Repeating each build reused its outputs.

A separate original STEMlab 125-14 LED blinker build generated a fresh XSA,
device tree, PL overlay, first-stage bootloader and `boot.bin`. It passed
timing with 12.116 ns setup slack and 0.050 ns hold slack.

### Routed timing

The builds used `ENFORCE_TIMING=1`. Values are worst setup and hold slack
in nanoseconds. Each final report also passed the pulse-width check.
These results cover the specified constraints. External converter interface
timing still needs separate verification.

| Board or preset | Instrument | Setup (ns) | Hold (ns) |
| --- | --- | ---: | ---: |
| alpha250 | fft | 0.119 | 0.005 |
| alpha250 | phase-noise-analyzer | 0.061 | 0.030 |
| alpha250 | adc-dac-bram | 0.019 | 0.013 |
| alpha250 | adc-dac-dma | 0.153 | 0.014 |
| alpha15 | signal-analyzer | 0.134 | 0.040 |
| alpha15 | adc-dac-bram | 0.058 | 0.058 |
| alpha15 | adc-dac-dma | 0.116 | 0.036 |
| alpha250-4 | fft | 0.189 | 0.035 |
| alpha250-4 | adc-bram | 0.111 | 0.043 |
| kria-kr260 | test | 5.876 | 0.011 |
| zedboard | led-blinker | 13.757 | 0.031 |
| zedboard | picoblaze | 12.502 | 0.034 |
| stemlab-125-14-gen2 | fft | 0.517 | 0.008 |
| stemlab-125-14-gen2 | phase-noise-analyzer | 0.253 | 0.015 |
| stemlab-125-14-pro-gen2 | fft | 0.517 | 0.008 |
| stemlab-125-14-pro-gen2 | phase-noise-analyzer | 0.253 | 0.015 |
| stemlab-125-14-pro-z7020-gen2 | fft | 0.438 | 0.009 |
| stemlab-125-14-pro-z7020-gen2 | phase-noise-analyzer | 0.500 | 0.008 |
| stemlab-125-14 | fft | 0.517 | 0.008 |
| stemlab-125-14 | phase-noise-analyzer | 0.253 | 0.015 |

The ALPHA15 results include the timing changes from `5a1d378e`, now in a
separate PR. BRAM passed after changing the implementation strategy. ALPHA15
DMA registers DAC data before capture, adding one 240 MHz cycle (4.17 ns).
Confirm the latency and sample alignment on hardware.

The ALPHA250 FFT passed with just 0.005 ns hold slack. Recheck timing on
the tagged build. Vivado also reported six BD 41-1347 reset warnings on
ALPHA250 DMA. The reset pulser registers its output on the ADC clock.
Confirm reset and acquisition behavior on hardware.

### SD image verification

The host lacked QEMU binfmt registration. The builds registered QEMU in
a temporary user and mount namespace for the ARM and ARM64 chroots.
For a standard installation, install `qemu-user-binfmt` on the host.

On ALPHA15 and ZedBoard, two parallel `install -D` commands raced to create
`etc/nginx`. After adding explicit `mkdir -p` steps, both builds started
from empty overlays and passed. The regression test checks directory
creation, installed contents and modes.

For each archive, the manifest matched the board, project, kernel,
U-Boot and Vivado versions. The partition table had two non-overlapping
partitions within the image. Each decompressed image matched its embedded
SHA-256. Checksums below cover the raw image inside each ZIP.

| Image | Commit | SHA-256 of .img |
| --- | --- | --- |
| `alpha15-signal-analyzer` | `a7a6a9ed336d` | `24db89dfdb11eeb6e980cfc4c47c1f3bb8082723451f2764b934cb86656f093f` |
| `alpha250-4-fft` | `5a1d378e3e6e` | `6ac3312b5265a159f3e4aa3e2b60b026f986969f15f6c1460a7be96f107922c9` |
| `alpha250-fft` | `bd4a74d932d6` | `af9a9f5c85a55abe47a5929516659175bcc596e3e5e30eea0251de86a27a7184` |
| `kria-kr260-test` | `603011884b0c` | `28a8e9f3ae4e886c5e257a50782cf5e3a5aed7d906fa36b3f1c096bfb52a3b84` |
| `red-pitaya-gen2-fft` | `5a1d378e3e6e` | `5d661c0b79382526e88c9309b23b6d387d0afd9a0947171b54e7d4a2191993a4` |
| `red-pitaya-pro-gen2-fft` | `5a1d378e3e6e` | `49697c82fc90ae6e2149ce0f62a2111b287b1909d65be544d041ea2ac8345688` |
| `red-pitaya-pro-z7020-gen2-fft` | `603011884b0c` | `81f48706ecb9b6da5fb12ab94f267a2c521079abf8d00a6d4b2edb13501a8d5e` |
| `red-pitaya-fft` | `bd4a74d932d6` | `7f17c7079ede58c2900a437040cb5af217d6a375f22dd16dcae46d0ef438d9c6` |
| `zedboard-led-blinker` | `a7a6a9ed336d` | `64df165973baafb7872cd93a5e8de56787438adb969d6a4c7edc8c850622123f` |

### Original STEMlab 125-14 hardware

The SD card readback matched the `red-pitaya-fft` image from `bd4a74d932d6`.
The board booted Ubuntu 26.04.1 with Linux `6.18.40-xilinx`, expanded the
root partition and negotiated full-duplex gigabit Ethernet with its factory
MAC. No systemd units failed. Management, HTTP, RPC and FFT redeployment
passed. FFT acquisition returned ten distinct 1024-bin spectra at 125 MS/s.
The phase-noise analyzer returned 16,385 finite bins over 180 segments with
no additional DMA overruns.

With OUT1 connected directly to IN1 in LV mode, three captures per tone
peaked at bins 128 and 256 of a 2048-point FFT for 7.8125 and 15.625 MHz,
respectively. The phase-noise `make test` measured 0.00500874 rad² against
0.005 rad² expected (+0.17%) for 0.1 rad sinusoidal phase modulation at
6103.515625 Hz. The FFT instrument was restored with both outputs muted.

The eight other 2026.2 images still need physical checks. The following earlier
results apply only to their recorded revisions.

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
physical tests were still open at that point.

## Physical hardware

The November candidate had no recorded physical boot or instrument tests. Earlier
[Red Pitaya runtime measurements](os/api/tests/native-runtime-evidence.md)
apply to their recorded revisions.

The earlier ALPHA15 loopback results came from a draft branch. V1 already
disables zero-copy sends by default, addressing the temporary reply lifetime
issue reported there. See the [2025.1 hardware results](#alpha15-hardware-with-vivadovitis-20251)
for the subsequent startup and three-band checks.
[ALPHA15 loopback record #681](https://github.com/Koheron/koheron-sdk/pull/681),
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

## ALPHA15 hardware with Vivado/Vitis 2025.1

On 17 December the ALPHA15 booted a separate image built from `f9b6dcf80949`
on Ubuntu 24.04 with the 2025.1 tools. The SD readback matched the raw image
SHA-256 `e3392594e708bf4cc85aa0d7ee218991ad9fe6eb9307c47ca5ffc82882c01cea`.
Ubuntu 26.04.1 and Linux 6.18.40 booted, the root filesystem grew to 59 GiB
and Ethernet acquired a DHCP lease on reboot.

Signal Analyzer passed eight million-sample DMA captures and 20,535 spectrum
reads across four concurrent clients in 60 seconds with 114 status checks
and no service restarts. The first legacy `read_psd` reply was all zeros.
The snapshot API reported sequence zero while warming up. All three bands
published finite, nonzero data within about six seconds of activation.
In the original BRAM 0.1.0 loopback, two of 1,200 captures fell below
35 dB SINAD near 3 MHz on the 2 V range.

### BRAM 0.2.0 follow-up

The board received the [BRAM instrument](examples/alpha15/adc-dac-bram/README.md)
from `b5373f345a9b` over Ethernet. The ZIP SHA-256 was
`e2ecd311adf54e084edf4adda7a9735ecc47a4706d76382d8bc0e4f1b9df871a`.
Routed setup and hold slack were +0.082 and +0.042 ns with six bus skew
checks. XSim passed the completion test at counter width 15. Both ALPHA15
and ALPHA250 ARM servers built and passed the host driver fixtures.
`make check` passed 52 configurations and 190 host tests.

With DAC0 connected to ADC0 and DAC1 to ADC1, changing the waveform
before every capture produced 76 failures in 480 reads on 0.1.0 and zero
in 480 reads on 0.2.0. The 12-frequency sweep on both channels and ranges
passed 960 captures including 48 first reads after waveform changes.
The maximum absolute sine-fit residual was 121.7 codes across 31,457,280
samples, below the 200-code threshold. Twenty manual-trigger and legacy
read pairs and 80 checked captures across four concurrent clients passed.

In the repeated 1,200-capture test, no capture fell below 35 dB SINAD.
Median SINAD at 2.996 MHz remained lower on the 2.048 V range (47.7 and
48.2 dB) than on the 8.192 V range (59.1 dB on both channels). These
measurements include the DAC and analog loopback. Both DAC waveforms were
cleared and Signal Analyzer was restored.

### DMA 0.2.0 follow-up

The original card image contains DMA 0.1.0. The board received the updated
instrument ZIP from `1e4b7caca758` over Ethernet. Its SHA-256 was
`c26b7fe868c9df3dd92c37d250454d54d16b6190f0c823018cd9b3136ec79e98`.
Setup and hold slack were +0.273 and +0.043 ns with ten bus skew checks.
The packetizer simulation, C++ driver tests and `make check` passed
(52 configurations and 188 host tests).

With DAC0 connected to ADC0 and DAC1 to ADC1, the [loopback test](examples/alpha15/adc-dac-dma/README.md)
checked 128 acknowledged chunks in a 16 MiB upload. ADC0 and ADC1 measured
about 0.288 and 0.287 Vpp, the difference 0.0013–0.0015 Vpp and the sum
0.5744–0.5748 Vpp. A further 48 captures of 4,194,304 samples covered both
ranges, four channel modes and tones near 300 kHz and 1 MHz. Three instrument
restarts with zeroed playback produced no repeated startup pattern. Signal
Analyzer was restored and published all three bands.

## Tag and artifact scope

- Decide which board image presets, if any, to publish with `V1.0`. Use the
  selected tag to build those artifacts so their manifests identify the release
  commit and tag. Record SHA-256 checksums alongside the image archives.

See the [release notes](RELEASE_NOTES.md) for changes and the
[migration guide](MIGRATING.md) for V0 project ports.
