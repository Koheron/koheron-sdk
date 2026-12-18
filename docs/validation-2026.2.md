# Ubuntu 26.04 and Vivado/Vitis 2026.2 validation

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

The eight other 2026.2 images still need physical checks.
