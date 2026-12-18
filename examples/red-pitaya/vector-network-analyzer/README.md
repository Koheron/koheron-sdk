# Red Pitaya vector network analyzer

Measure forward transmission through a cable or filter from 1 kHz up to 50 MHz.
A swept sine wave probes many frequencies in one capture. A direct cable
measurement provides the reference for magnitude and phase.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first. Check the device and receiver limits. The
level in dBFS describes digital amplitude, not calibrated power.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/vector-network-analyzer/stemlab-125-14.mk HOST=192.168.1.100
```

## Measure a filter

Open `http://<board-ip>/` and start at a low source level. Use the same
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
