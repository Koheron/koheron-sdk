# Red Pitaya phase-noise analyzer

Measure how phase fluctuations are distributed around a carrier. The analyzer
mixes each input with a local oscillator, extracts phase and estimates its
spectrum. The horizontal axis shows frequency offset from the carrier. Use it to
compare oscillators or spot periodic modulation.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board.
Open `http://<board-ip>/koheron/` and click **Run** next to
 `phase-noise-analyzer` under **Installed instruments**.

The build command targets the original STEMlab 125-14. For Gen 2, use the
[selector for your model](../../README.md#red-pitaya).

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first.
Use a stable source within the board’s input limits.

## Measure a steady carrier

Open `http://<board-ip>/` in a browser.

1. Select the first ADC and connect the carrier to IN1. Check the input range
   first.
2. Set the local oscillator frequency for each connected input to the carrier
   frequency. Check that the carrier is present before interpreting the noise
   floor.
3. Start acquisition and let the average accumulate. With 1 kHz phase modulation,
   look for a line at a 1 kHz offset from the carrier.

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/phase-noise-analyzer/stemlab-125-14.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
