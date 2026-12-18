# Red Pitaya vector network analyzer

Measure forward transmission through a cable or filter from 1 kHz up to 50 MHz.
A swept sine wave probes many frequencies in one capture. A direct cable
measurement provides the reference for magnitude and phase.

## Before you start

Use a [V1 image](../../../os/README.md#flashing-an-existing-image) for the original STEMlab 125-14.

[Check DMA memory](../../README.md#dma-memory) on older or custom images.
The source setting is relative to digital full scale. Measure the voltage
across the intended load before connecting the device.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/red-pitaya/vector-network-analyzer/stemlab-125-14.mk HOST=192.168.1.100
```

## Measure a filter

Open `http://<board-ip>/` and set **Source** to −40 dBFS. Use the same
cables for both measurements.

| Step | Connections | Action |
| --- | --- | --- |
| 1. Calibrate | OUT1 → cable → IN1 | **Record thru** then **Acquire thru** |
| 2. Check | Leave the cable in place | **Run sweep** |
| 3. Measure | OUT1 → filter → IN1 | **Run sweep** again |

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
- [Configuration](stemlab-125-14.mk)
