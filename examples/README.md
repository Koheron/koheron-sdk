# Choose an instrument

Start with your board below. Each guide describes the measurement, connections
and a first experiment. Run commands from the [SDK root](../README.md).
Replace `192.168.1.100` with the board address.

Use a V1 image for V1 instruments. Boards ship with V0. If an instrument is
already running, you can skip deployment. For a bundled instrument, select
it under **Installed instruments** at `http://<board-ip>/koheron/` and click **Run**. To build from source, follow the
[host setup](../README.md#requirements) first. Deployment replaces the
currently running instrument.

For Python examples, run `make koheron_python` once on the host. A script that
opens a Matplotlib window needs a graphical desktop. Check input ranges and
disconnect sensitive loads before enabling outputs.

## V1.0 SD images

Download the ZIP for your board, then follow the [flashing instructions](../os/README.md#flashing-an-existing-image).

| Board | Starts on boot | Also installed |
| --- | --- | --- |
| [ALPHA15](https://assets.koheron.com/sdk/images/koheron-alpha15_v1.0.zip) | Signal analyzer | ADC/DAC BRAM and DMA |
| [ALPHA250](https://assets.koheron.com/sdk/images/koheron-alpha250_v1.0.zip) | FFT | ADC/DAC BRAM and DMA, phase-noise analyzer |
| [ALPHA250-4](https://assets.koheron.com/sdk/images/koheron-alpha250-4_v1.0.zip) | FFT | ADC BRAM |

## ALPHA15

- [ADC/DAC with block RAM](alpha15/adc-dac-bram/) — Play a waveform and capture 32,768 samples per input.
- [ADC/DAC with DMA](alpha15/adc-dac-dma/) — Play and record waveforms too long for on-chip memory.
- [ADC0 recorder](alpha15/adc-stream-to-disk/) — Record a continuous 15 MS/s stream on your computer.
- [Decimator](alpha15/decimator/) — Measure slow signals without transferring all 15 million input samples per second.
- [Signal analyzer](alpha15/signal-analyzer/) — View the frequency content of an input signal in real time.
- [Voltage-controlled oscillator](alpha15/vco/) — Convert changes in input voltage into changes in output frequency.

## ALPHA250

- [ADC/DAC with block RAM](alpha250/adc-dac-bram/) — Play a waveform and capture 65,536 samples per input.
- [ADC/DAC with DMA](alpha250/adc-dac-dma/) — Play and record waveforms too long for on-chip memory.
- [Chirp response measurement](alpha250/adc-dma-chirp/) — Measure how a cable changes magnitude and phase across frequency.
- [Digital phase-locked loops](alpha250/dpll/) — Track the phase of two input signals independently.
- [FFT spectrum analyzer](alpha250/fft/) — View the frequency content of an input signal in real time.
- [Minimal instrument](alpha250/loopback/) — Start a new instrument from the board’s standard ADC, clock and register setup.
- [Phase modulator](alpha250/phase-modulator/) — Generate two sine carriers and vary their phase independently.
- [Phase-noise analyzer](alpha250/phase-noise-analyzer/) — Measure how phase fluctuations are distributed around a carrier.
- [Network throughput](alpha250/tests-network/) — Measure how quickly a Python client can download data from the board.
- [Voltage-controlled oscillators](alpha250/vco/) — Control two output frequencies with analog input voltages.
- [Vector network analyzer](alpha250/vector-network-analyzer/) — Measure forward transmission through a cable or filter from 1 kHz up to 100 MHz.

## ALPHA250-4

- [Four-channel block RAM capture](alpha250-4/adc-bram/) — Capture a short waveform from all four inputs with a single trigger.
- [Four-channel DMA capture](alpha250-4/adc-dma/) — Record four inputs simultaneously at 200 MS/s.
- [FFT spectrum analyzer](alpha250-4/fft/) — View the frequency content of an input signal in real time.
- [Phase-noise analyzer](alpha250-4/phase-noise-analyzer/) — Measure how phase fluctuations are distributed around a carrier.

## Red Pitaya

The FFT, phase-noise analyzer and LED blinker support all four selectors.

| Board | Configuration file |
| --- | --- |
| Original STEMlab 125-14 | `stemlab-125-14.mk` |
| Gen 2 | `stemlab-125-14-gen2.mk` |
| PRO Gen 2 | `stemlab-125-14-pro-gen2.mk` |
| PRO Z7020 Gen 2 | `stemlab-125-14-pro-z7020-gen2.mk` |

- [Single ADC readings](red-pitaya/adc-dac/) — Read both analog inputs from Python without capturing a waveform.
- [Waveform loopback](red-pitaya/adc-dac-bram/) — Play two periodic waveforms from FPGA block RAM and plot both inputs.
- [Built-in self-test](red-pitaya/bist/) — Check board health and collect repeatable performance measurements.
- [Four-board synchronization](red-pitaya/cluster/) — Distribute a common clock and triggers across four boards.
- [Decimator](red-pitaya/decimator/) — Reduce the sample rate of IN1 in the FPGA before sending samples to the computer.
- [Dual sine generator](red-pitaya/dual-dds/) — Generate a separate sine wave on each output.
- [FFT spectrum analyzer](red-pitaya/fft/) — View the frequency content of an input signal in real time.
- [LED blinker](red-pitaya/led-blinker/) — Control the board LEDs from Python.
- [Phase-noise analyzer](red-pitaya/phase-noise-analyzer/) — Measure how phase fluctuations are distributed around a carrier.
- [Pulse generator](red-pitaya/pulse-generator/) — Generate repeated Gaussian pulses and record the response on the ADC inputs.
- [Vector network analyzer](red-pitaya/vector-network-analyzer/) — Measure forward transmission through a cable or filter from 1 kHz up to 50 MHz.

## ZedBoard

- [LED blinker](zedboard/led-blinker/) — Control the board LEDs from Python.
- [PicoBlaze processor](zedboard/picoblaze/) — Load small assembly programs into a processor implemented in the FPGA.

## Kria KR260

- [Startup test](kria-kr260/test/) — Check that a standalone C++ instrument can load a bitstream, map memory and report readiness.
