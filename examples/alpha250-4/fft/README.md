# ALPHA250-4 FFT spectrum analyzer

Compare signal levels at four points in a circuit. Each trace shows the
spectrum of one input. A reference holds the first trace on screen while
you inspect another input. This works best with a steady, repeatable signal.

## Before you start

Use the [ALPHA250-4 V1.0 image](../../README.md#v10-sd-images).
This instrument starts automatically on first boot.

Use an external source within the input ratings. This board has four RF inputs
and no RF signal generator.

## Compare two paths

1. Split a steady sine wave, for example 10 MHz, between IN0 and IN2. Use
   matched cables and keep both inputs within their ratings.
2. Open `http://<board-ip>/`, select **ADC 0** and capture a reference.
3. Select **ADC 2**. The two peaks should be at the same frequency. A height
   difference indicates a level difference between the two paths.
4. Swap the cables at the board. If the lower peak follows the cable, check
   the source, splitter and cables before investigating the ADC.

| Input buttons | Converter |
| --- | --- |
| ADC 0 and ADC 1 | First pair |
| ADC 2 and ADC 3 | Second pair |

The traces were acquired at different times. To compare a single pulse across
all four inputs, use [four-channel BRAM](../adc-bram/).

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha250-4/fft/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
