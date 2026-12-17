# V1.0 release validation

The candidate is V1 commit `199b8abb`. Since the initial candidate at
`77861da8`, the only source change is the web test dependency update to
`undici` 8.12.3. [Dependency update #905](https://github.com/Koheron/koheron-sdk/pull/905)

The checks below were run on 23 November 2026 on Ubuntu 24.04 with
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

- The proposed Linux default change remains open. Including it would change
  the kernel used in the image and boot checks.
  [Linux update #902](https://github.com/Koheron/koheron-sdk/pull/902)
- Decide which board image presets, if any, to publish with `V1.0`. Use the
  selected tag to build those artifacts so their manifests identify the release
  commit and tag. Record SHA-256 checksums alongside the image archives.

See the [release notes](RELEASE_NOTES.md) for changes and the
[migration guide](MIGRATING.md) for V0 project ports.
