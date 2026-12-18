# ALPHA250 instruments

The [V1.0 image](../README.md#v10-sd-images) starts in FFT. Open
`http://<board-ip>/koheron/` to run any of the other installed instruments.

## On the SD card

| Instrument | First experiment |
| --- | --- |
| [FFT](fft/) | Move a tone and compare it with a saved spectrum. |
| [Phase-noise analyzer](phase-noise-analyzer/) | Find a 1 kHz modulation on a 10 MHz carrier. |
| [ADC/DAC BRAM](adc-dac-bram/) | Check both channels with distinct tones at two sample rates. |
| [ADC/DAC DMA](adc-dac-dma/) | Measure whether playback and capture align across 300 starts. |

## Other instruments to build

- **Transmission.** Use the [network analyzer](vector-network-analyzer/) for
  calibrated sweeps in a browser or [chirp capture](adc-dma-chirp/) to process
  one raw record in Python.
- **Signal generation.** Use [phase modulation](phase-modulator/) for a known
  modulation signal or [VCO](vco/) to control frequency with an input voltage.
- **Feedback.** Use the [DPLL](dpll/) to compare an input with a reference
  and generate a correction signal.
- **Development.** Start a [minimal design](loopback/) or
  [measure network throughput](tests-network/).

[All boards and setup](../README.md)
