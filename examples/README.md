# Choose an instrument

[ALPHA15](#alpha15) · [ALPHA250](#alpha250) · [ALPHA250-4](#alpha250-4) ·
[Red Pitaya](#red-pitaya) · [ZedBoard](#zedboard) · [Kria KR260](#kria-kr260)

## What do you want to measure?

| Question | Start with | What to look for |
| --- | --- | --- |
| Which frequencies are present? | FFT or signal analyzer | Peaks at the tone and its harmonics |
| How stable is an oscillator? | Phase-noise analyzer | Phase fluctuations at offsets from the carrier |
| What does a filter change? | Vector network analyzer | Gain and phase relative to a direct cable |
| What happened at a particular instant? | Block RAM (BRAM) | A short record of individual samples |
| How does a signal evolve over a longer interval? | Direct memory access (DMA) | A longer record in board RAM |

For example, a 10 MHz carrier with 1 kHz phase modulation can produce sidebands
at 9.999 and 10.001 MHz. The ALPHA250 FFT at 250 MS/s has bins about 30.5 kHz
apart, so those lines fall too close together to resolve. The
[phase-noise analyzer](alpha250/phase-noise-analyzer/) removes the carrier
and shows the modulation at **1 kHz offset**.

## Start an instrument

1. Boot a V1 image. Boards ship with V0. If you need an image, see the
   [downloads below](#v10-sd-images) or [build one](../os/README.md).
2. Open `http://<board-ip>/` for the running instrument. To switch, go to
   `http://<board-ip>/koheron/` and click **Run** next to its name.
3. If the instrument is missing, follow the [host setup](../README.md#requirements)
   and the deployment command in its guide. Deployment replaces the running instrument.

Run shell commands from the SDK root, replacing `192.168.1.100` with the board’s
address. For Python examples, run `make koheron_python` once. Plotting examples
need a graphical desktop. Check input ranges and disconnect sensitive loads
before enabling outputs.

## V1.0 SD images

Download the ZIP for your board, then follow the [flashing instructions](../os/README.md#flashing-an-existing-image).

| Board | Starts on boot | Also installed |
| --- | --- | --- |
| [ALPHA15](https://assets.koheron.com/sdk/images/koheron-alpha15_v1.0.zip) | Signal analyzer | ADC/DAC BRAM and DMA |
| [ALPHA250](https://assets.koheron.com/sdk/images/koheron-alpha250_v1.0.zip) | FFT | ADC/DAC BRAM and DMA, phase-noise analyzer |
| [ALPHA250-4](https://assets.koheron.com/sdk/images/koheron-alpha250-4_v1.0.zip) | FFT | ADC BRAM |

## DMA memory

The V1.0 ALPHA images above already reserve the DMA buffer. On an older or
custom image, run these checks **on the board** before starting a DMA instrument.

```sh
ls /proc/device-tree/reserved-memory/dma-buffer@*/no-map
sudo grep 'System RAM' /proc/iomem
```

| Board | Expected node | Last System RAM address |
| --- | --- | --- |
| 512 MiB ALPHA and STEMlab boards | `dma-buffer@18000000` | `17ffffff` |
| STEMlab PRO Z7020 Gen 2 with 1 GiB | `dma-buffer@20000000` | `1fffffff` |

If the node is missing or System RAM overlaps the buffer, install the current
[board image](../os/README.md) and reboot. An instrument upload cannot change
the [memory reserved at boot](../os/tests/dma-reservation/README.md).

## ALPHA15

For a quick look at a signal, start with the [signal analyzer](alpha15/signal-analyzer/).
For raw data, choose by duration.

| Instrument | At 15 MS/s | Inputs |
| --- | --- | --- |
| [BRAM](alpha15/adc-dac-bram/) | 2.18 ms per trigger | Both inputs captured together |
| [DMA](alpha15/adc-dac-dma/) | 280 ms per trigger | One input, sum or difference |
| [Recorder](alpha15/adc-stream-to-disk/) | Continuous at about 60 MB/s | ADC0 to a file on the host |

- [Decimator](alpha15/decimator/) — Measure slow signals without transferring all 15 million input samples per second.
- [Voltage-controlled oscillator](alpha15/vco/) — Convert changes in input voltage into changes in output frequency.

## ALPHA250

[Choose by experiment](alpha250/) or use the links below.

| Task | Instruments |
| --- | --- |
| Inspect a signal | [FFT](alpha250/fft/) · [Phase noise](alpha250/phase-noise-analyzer/) |
| Check a loopback | [Two-channel BRAM](alpha250/adc-dac-bram/) · [DMA alignment](alpha250/adc-dac-dma/) |
| Measure transmission | [Calibrated sweep](alpha250/vector-network-analyzer/) · [Raw chirp capture](alpha250/adc-dma-chirp/) |
| Generate a signal | [Phase modulator](alpha250/phase-modulator/) · [Voltage-controlled oscillators](alpha250/vco/) |
| Control an oscillator | [Digital phase-locked loops](alpha250/dpll/) |
| Develop an instrument | [Minimal design](alpha250/loopback/) · [Network throughput](alpha250/tests-network/) |

## ALPHA250-4

| Compare | Instrument | What you get |
| --- | --- | --- |
| Arrival times | [Block RAM](alpha250-4/adc-bram/) | Four traces from one trigger, 262 µs at 250 MS/s |
| Longer events | [DMA](alpha250-4/adc-dma/) | Four simultaneous traces, 80 ms at 200 MS/s by default |
| Signal levels | [FFT](alpha250-4/fft/) | A live spectrum over a saved reference |
| Phase fluctuations | [Phase noise](alpha250-4/phase-noise-analyzer/) | Two phase differences and their cross-spectrum |

## Red Pitaya

The FFT, phase-noise analyzer and LED blinker support all four selectors.

| Board | Configuration file |
| --- | --- |
| Original STEMlab 125-14 | `stemlab-125-14.mk` |
| Gen 2 | `stemlab-125-14-gen2.mk` |
| PRO Gen 2 | `stemlab-125-14-pro-gen2.mk` |
| PRO Z7020 Gen 2 | `stemlab-125-14-pro-z7020-gen2.mk` |

### All four models

| To do this | Use |
| --- | --- |
| Check the network and Python connection without any cables on the inputs | [LED blinker](red-pitaya/led-blinker/) |
| Identify a tone or its harmonics | [FFT](red-pitaya/fft/) |
| Measure phase fluctuations close to the carrier | [Phase-noise analyzer](red-pitaya/phase-noise-analyzer/) |

### Original STEMlab 125-14 only

| To do this | Use |
| --- | --- |
| Read an input | [Single readings](red-pitaya/adc-dac/) · [Filtered stream](red-pitaya/decimator/) |
| Generate waveforms | [Dual sine generator](red-pitaya/dual-dds/) · [Pulse generator](red-pitaya/pulse-generator/) |
| Compare input and output | [Waveform loopback](red-pitaya/adc-dac-bram/) · [Vector network analyzer](red-pitaya/vector-network-analyzer/) |
| Test a board or synchronize a group | [Built-in self-test](red-pitaya/bist/) · [Four-board synchronization](red-pitaya/cluster/) |

## ZedBoard

- [LED blinker](zedboard/led-blinker/) — Control the board LEDs from Python.
- [PicoBlaze processor](zedboard/picoblaze/) — Load small assembly programs into a processor implemented in the FPGA.

## Kria KR260

- [Startup test](kria-kr260/test/) — Check that a standalone C++ instrument can load a bitstream, map memory and report readiness.
