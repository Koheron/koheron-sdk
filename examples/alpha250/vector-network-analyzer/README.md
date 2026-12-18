# ALPHA250 vector network analyzer

Measure forward transmission through a cable or filter from 1 kHz up to 100 MHz.
A swept sine wave probes many frequencies in one capture. A direct cable
measurement provides the reference for magnitude and phase.

## Before you start

Boot the [V1 image](../../README.md#v10-sd-images) for your board.

[Check DMA memory](../../README.md#dma-memory) on older or custom images.
The source setting is relative to digital full scale. Measure the voltage
across the intended load before connecting the device.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/alpha250/vector-network-analyzer/config.mk HOST=192.168.1.100
```

## Measure a filter

Open `http://<board-ip>/` and set **Source** to −40 dBFS. Use the same
cables for both measurements.

| Step | Connections | Action |
| --- | --- | --- |
| 1. Calibrate | OUT0 → cable → IN0 | **Record thru** then **Acquire thru** |
| 2. Check | Leave the cable in place | **Run sweep** |
| 3. Measure | OUT0 → filter → IN0 | **Run sweep** again |

The direct connection should read close to **0 dB** and **0°** after
calibration. If it does not, repeat the thru measurement before inserting
the filter. Recalibrate whenever you change the cables or sweep settings.

For a low-pass filter, find the flat part of the passband and place a marker
where the response first falls 3 dB below that level. This gives an estimate
of the cutoff frequency. Phase becomes unreliable where the transmitted
signal falls into the noise.

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
