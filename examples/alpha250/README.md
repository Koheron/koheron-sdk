# ALPHA250 instruments

The [V1.0 image](../README.md#v10-sd-images) starts in FFT. Open
`http://<board-ip>/koheron/` to run any of the other installed instruments.

## Installed instruments

| Instrument | Function |
| --- | --- |
| [FFT](fft/) | 8,192-point spectrum analyzer and two signal generators |
| [Phase noise](phase-noise-analyzer/) | Phase fluctuations versus frequency offset |
| [BRAM](adc-dac-bram/) | 65,536 samples per input |
| [DMA](adc-dac-dma/) | Waveform playback and capture in board RAM |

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
