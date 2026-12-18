# ALPHA250 phase-noise analyzer

Measure how phase fluctuations are distributed around a carrier. The analyzer
mixes each input with a local oscillator, extracts phase and estimates its
spectrum. The horizontal axis shows frequency offset from the carrier. Use it to
compare oscillators or spot periodic modulation.

## Before you start

Use the [ALPHA250 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`phase-noise-analyzer` under **Installed instruments**.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first.
Use a stable source within the board’s input limits.

## Measure a steady carrier

Open `http://<board-ip>/` in a browser.

1. Select ADC0 and connect the carrier to IN0.
2. Set the local oscillator frequency for each connected input to the carrier
   frequency. Check that the carrier is present before interpreting the noise
   floor.
3. Start acquisition and let the average accumulate. With 1 kHz phase modulation,
   look for a line at a 1 kHz offset from the carrier.

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [Test guide](tests/README.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
