# V1.0 release validation

V1.0 is a source release. The [release notes](RELEASE_NOTES.md) compare it
with V0. The image checksums below identify test builds. Hardware coverage
varies by board. The original image tests used the in-tree client.
The Python client retest below used the published package.

| Board | Evidence | Next hardware check |
| --- | --- | --- |
| STEMlab 125-14 PRO Gen 2 | Full preset built and SD readback verified | Physical validation deferred for V1.0 |
| ALPHA15 | Earlier custom image booted and passed BRAM loopback. Updated analyzer server tested separately | Boot the standard preset with analyzer 0.1.2 and repeat raw capture, spectrum and loopback tests |
| ALPHA250 | DMA, FFT and phase noise analyzer (PNA) tested with individual updates | Repeat on a fresh preset image and measure sustained sample coverage |
| ALPHA250-4 | [Full preset](#alpha250-4-preset-at-4e12b5d5) booted and acquired all four inputs | Check channel mapping and amplitude with a known analog signal |

## Host and image checks at `f94141b7`

On Ubuntu 24.04, `make doctor TARGET=check` and `make check` passed
(52 configurations and 175 host tests). [GitHub Actions](https://github.com/Koheron/koheron-sdk/actions/runs/50080424155)
also passed the standalone C++ client suite.

The clean V1 checkout used Vivado/Vitis 2025.1 and the Xilinx 2026.1 Linux
and U-Boot sources. The following command built the Zynq-7010, 512 MiB
[PRO Gen 2 variant](boards/red-pitaya/README.md#hardware-differences).
The Zynq-7020, 1 GiB model has a separate preset.

```sh
MAKEFLAGS='VIVADO_VERSION=2025.1 ENFORCE_TIMING=1' N_CPUS=6 ./build.sh red-pitaya-pro-gen2
```

| Instrument | Worst setup slack | Worst hold slack |
| --- | ---: | ---: |
| FFT 0.3.0 (default) | +0.691 ns | +0.014 ns |
| PNA 1.3.3 | +0.556 ns | +0.014 ns |

Both designs passed routed timing for the constrained paths. Some external
converter delays remain unconstrained. See the [FFT guide](examples/red-pitaya/fft/README.md).
The partition layout, boot files and both embedded instrument packages
were checked. The raw image in `red-pitaya-pro-gen2-fft.zip` and the full
291,504,128-byte region read back from the card matched SHA-256
`7fe98328a07805cd9631774bc43e7f8ffa8baa34832dc6f2a8db53b24ac041bd`.
Physical boot has yet to be tested.

## ALPHA250-4 preset at `4e12b5d5`

The [documentation merge](https://github.com/Koheron/koheron-sdk/commit/4e12b5d5a2cb6d996a78c5c60dd755d5d79009b3)
left the build inputs unchanged from `f94141b7`. A clean checkout built
the standard preset with Vivado/Vitis 2025.1 and enforced routed timing.

| Instrument | Worst setup slack | Worst hold slack |
| --- | ---: | ---: |
| FFT 0.2.1 (default) | +0.189 ns | +0.018 ns |
| ADC BRAM 0.2.1 | +0.064 ns | +0.067 ns |

Vivado warned about two pin assignments for the unused `adc0_clk_in`
interface. Both designs placed the active `adc1_clk_in` and `clk_gen_in`
pairs on their assigned pins. All three bootloader DDR initialization
tables matched ALPHA250's. All seven FFT workspace tests passed.

- ZIP SHA-256 for `alpha250-4-fft.zip` was
  `4aa6d89537f38e14b1e5662d67968dae3af40ba498b98ff17dd5ad5fe6d19b39`.
- The raw image and 291,504,128-byte SD readback matched SHA-256
  `6a9ce3b03844a76a8f24426fb0ccc9a1e884ec36cabc98e0d080038b945ea50b`.

The board booted, negotiated Gigabit Ethernet and expanded the root
filesystem to 59 GiB. Both installed instrument ZIPs matched the build.
The management API and FFT web page responded.

### Supply limit and concurrent acquisition

With the bench supply limited to 1 A, the board reset twice during
concurrent memory and FFT tests. The last reset set the power-on reset
bit in `REBOOT_STATUS`. After the operator raised the limit to 2 A and
rebooted, the same workload and an extended run passed. The supply voltage
and current were not logged, so the cause of the resets remains unconfirmed.

- The memory test wrote and verified a 192 MiB userspace allocation in
  162 passes using constant, alternating and address-dependent patterns.
- At 250 MS/s per ADC, both FFT engines returned 768 finite spectra per
  input across four inputs. Each group of 12 contained 12 distinct spectra.
  All 89 status polls showed the same server invocation and zero restarts.
- After switching to ADC BRAM, 24 triggers produced 24 distinct captures
  of 65,536 samples per input. FFT was restored and all four inputs
  returned fresh spectra again. The boot ID stayed unchanged and the
  kernel journal reported no errors.

These tests checked acquisition and stability. No known analog stimulus
was used to verify physical channel mapping or absolute amplitude.

### Python client retest

With `koheron==1.0.0` installed from PyPI, `make status` and `make logs`
returned the running FFT instrument status and recent logs. The
[FFT example](examples/alpha250-4/fft/python/fft.py) read 12 distinct,
finite spectra from each engine at 250 MS/s without changing the selected
channel or redeploying the instrument. This read-only check covered ADC0
and ADC2. The four-input tests above used the original client.

## Hardware tests on earlier builds

### ALPHA15 custom image and analyzer update

The image from `a08c82c4daf4` included signal analyzer and standalone
decimator 0.1.1, plus BRAM 0.2.0 from `b5373f345a9b` and DMA 0.2.1 from
`65b9a81a9c13`. The standard ALPHA15 preset omits the standalone decimator.
The raw image and SD readback matched SHA-256
`b66ec5bdf83f7282ae084ba0a145585b5c2ddca4487ec9c4fd6a089a90c597b9`.

The [ADC delay group fix](https://github.com/Koheron/koheron-sdk/pull/921)
placed the controller and all five input delays in one clock region in
both routed designs. The following checks ran on the board.

- Ethernet negotiated 1 Gbit/s and acquired a DHCP lease. The root filesystem
  grew to 59 GiB. Both ADC calibrations passed and no systemd units failed.
- After about six seconds of warmup, all three analyzer bands advanced
  across ten polls with finite data. With a nominal 0.128 V RMS digital
  stimulus crossing the old signed limits, the low and middle bands read
  0.12585–0.12831 V RMS. The standalone decimator was built and simulated
  but still needs a functional test on hardware.
- With DAC0 connected to ADC0 and DAC1 to ADC1, all 96 BRAM captures passed
  while swapping the two tones. The unwanted tone stayed below −86 dBc.

For [the raw capture fix](https://github.com/Koheron/koheron-sdk/pull/922),
the updated server temporarily ran with the 0.1.1 FPGA. The
[DMA freshness check](examples/alpha15/signal-analyzer/TESTING.md#raw-dma-capture-check)
verified all 30 million words on the first reads after switching between
sum, difference and ADC0. Hardware timeouts were not injected. The original
server was restored and all three bands resumed publishing.

### ALPHA250 instrument tests

With each DAC connected to its matching ADC, the
[trigger change](https://github.com/Koheron/koheron-sdk/pull/913) and
[DMA overlay update](https://github.com/Koheron/koheron-sdk/pull/914)
gave a consistent 34-sample delay across 600 starts. All 12 short transfers
passed, and both channels returned 256 correct blocks each. Across 40 PNA
spectra at 200 and 250 MS/s, the peak stayed at bin 64.

With a temporary [carrier power update](https://github.com/Koheron/koheron-sdk/pull/918),
mean PNA power agreed with integrated FFT power within 0.010 dB across
four coherent tones, two sample rates and both ADCs. This checks relative
scaling with the same ADC calibration. Absolute power accuracy and
multi-tone behavior remain unverified.

An earlier [Red Pitaya coverage test](server/drivers/phase-noise/tests/critical-path-validation.md)
at `bf41e191` reported ring overruns at CIC 20 and full unique-sample
coverage at CIC 50. Valid spectra alone cannot establish continuous
capture. Track sustained throughput separately in
[issue #810](https://github.com/Koheron/koheron-sdk/issues/810).

## Validating additional images

1. Select the board preset with `./build.sh --list` and use the
   [documented toolchain](RELEASE_NOTES.md#toolchains-and-defaults).
   Repeat affected checks if the inputs change.
2. Build the selected presets from a clean checkout of the release tag.
   Verify the commit and tag in each manifest. Record separate SHA-256
   checksums for the distributed ZIP and its raw image.
3. For each image, record the board variant and image digest alongside
   first boot, root partition growth, Ethernet, management status and the
   default instrument's RPC and web results. Verify the factory MAC on
   STEMlab. Deploy an instrument and record the applicable hardware test.
   See [deployment and test commands](docs/development.md#deployment-and-logs).

## Earlier validation records

The November candidate was V1 commit `199b8abb`. Since the initial candidate at
`77861da8`, the only source change was the web test dependency update to
`undici` 8.12.3. [Dependency update #905](https://github.com/Koheron/koheron-sdk/pull/905)

The November host and image checks ran on 23 November 2026 on Ubuntu 24.04 with
Vivado/Vitis 2025.1 and the SDK Docker builders. The release name follows
`V0.24` and the SDK image version is already `1.0`. The Python package uses
`1.0.0`. [Candidate source](https://github.com/Koheron/koheron-sdk/tree/199b8abb1388a41018c113a6877f713ab5e0d3d0)

### Host and simulation checks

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
AddressSanitizer and UndefinedBehaviorSanitizer. [ALPHA15 signal-analyzer host checks](examples/alpha15/signal-analyzer/TESTING.md#host-checks)

All seven ALPHA250-4 FFT workspace tests passed on `199b8abb`, covering the
four-input and two-engine mapping, control tuple, and selected-pair frequency
grid. [ALPHA250-4 FFT host checks](examples/alpha250-4/fft/TESTING.md#host-checks)

### Image builds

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

### Release preparation checks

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
physical tests were pending at that point.

### Physical hardware

Physical boot and instrument tests were pending at `199b8abb`. Earlier
[Red Pitaya runtime measurements](os/api/tests/native-runtime-evidence.md)
apply to their recorded revisions.

The earlier ALPHA15 loopback results came from a draft branch. V1 already
disables zero-copy sends by default, addressing the temporary reply lifetime
issue reported there. See the [2025.1 hardware results](#alpha15-hardware-with-vivadovitis-20251)
for the subsequent startup and three-band checks.
[ALPHA15 loopback record #681](https://github.com/Koheron/koheron-sdk/pull/681),
[Shared zero-copy fix #688](https://github.com/Koheron/koheron-sdk/pull/688)

At that point ALPHA250-4 still needed a fresh boot with the updated DDR
initialization and live acquisition on both ADC pairs. The November
candidate's generated DDR configuration and all three first-stage bootloader
DDR register tables matched ALPHA250's.
[DDR preset update #869](https://github.com/Koheron/koheron-sdk/pull/869)

### ALPHA15 hardware with Vivado/Vitis 2025.1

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

#### BRAM 0.2.0 follow-up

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

#### DMA 0.2.0 follow-up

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
