# Choose an instrument

[ALPHA15](#alpha15) · [ALPHA250](#alpha250) · [ALPHA250-4](#alpha250-4) ·
[Red Pitaya](#red-pitaya) · [ZedBoard](#zedboard) · [Kria KR260](#kria-kr260)

Select **Run** at `http://<board-ip>/koheron/`. Open the instrument UI at
`http://<board-ip>/`.

After [host setup](../README.md#requirements), run commands from the SDK root
with your board’s address in place of `192.168.1.100`. Python plots need a desktop.

## V1.0 SD images

Download the ZIP for your board, then follow the [flashing instructions](../os/README.md#flashing-an-existing-image).

| Board | Starts on boot | Also installed |
| --- | --- | --- |
| [ALPHA15](https://assets.koheron.com/sdk/images/koheron-alpha15_v1.0.zip) | Signal analyzer | ADC/DAC BRAM and DMA |
| [ALPHA250](https://assets.koheron.com/sdk/images/koheron-alpha250_v1.0.zip) | FFT | ADC/DAC BRAM and DMA, phase-noise analyzer |
| [ALPHA250-4](https://assets.koheron.com/sdk/images/koheron-alpha250-4_v1.0.zip) | FFT | ADC BRAM |

## ALPHA15

[Spectrum analyzer](alpha15/signal-analyzer/) · [Decimator](alpha15/decimator/) (3,662 samples/s) · [Dual VCO](alpha15/vco/)

| Instrument | At 15 MS/s | Inputs |
| --- | --- | --- |
| [BRAM](alpha15/adc-dac-bram/) | 2.18 ms per trigger | Both inputs captured together |
| [DMA](alpha15/adc-dac-dma/) | 280 ms per trigger | One input, sum or difference |
| [Recorder](alpha15/adc-stream-to-disk/) | Continuous at about 60 MB/s | ADC0 to a file on the host |

## ALPHA250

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

Set `CFG` to the file for your model in the instrument directory.

| Board | Configuration file |
| --- | --- |
| Original STEMlab 125-14 | `stemlab-125-14.mk` |
| Gen 2 | `stemlab-125-14-gen2.mk` |
| PRO Gen 2 | `stemlab-125-14-pro-gen2.mk` |
| PRO Z7020 Gen 2 | `stemlab-125-14-pro-z7020-gen2.mk` |

**All four models** · [LED blinker](red-pitaya/led-blinker/) · [FFT](red-pitaya/fft/) · [Phase-noise analyzer](red-pitaya/phase-noise-analyzer/)

**Original STEMlab 125-14 only**

- Inputs — [Single readings](red-pitaya/adc-dac/) · [Filtered stream](red-pitaya/decimator/)
- Outputs — [Dual sine generator](red-pitaya/dual-dds/) · [Pulse generator](red-pitaya/pulse-generator/)
- Transmission — [Waveform loopback](red-pitaya/adc-dac-bram/) · [Vector network analyzer](red-pitaya/vector-network-analyzer/)
- Diagnostics — [Built-in self-test](red-pitaya/bist/) · [Four-board synchronization](red-pitaya/cluster/)

## ZedBoard

- [LED blinker](zedboard/led-blinker/) — Control the board LEDs from Python.
- [PicoBlaze processor](zedboard/picoblaze/) — Load small assembly programs into a processor implemented in the FPGA.

## Kria KR260

- [Startup test](kria-kr260/test/) — Load the bitstream and map registers from standalone C++.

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
