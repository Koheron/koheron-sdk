# ALPHA250-4 phase-noise analyzer

Measure how phase fluctuations are distributed around a carrier. The analyzer
mixes each input with a local oscillator, extracts phase and estimates its
spectrum. The horizontal axis shows frequency offset from the carrier. The
differential measurement suppresses fluctuations shared by both inputs.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first.
Use a stable source within the board’s input limits.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250-4/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

## Measure a steady carrier

Open `http://<board-ip>/` in a browser.

1. Split the same carrier into IN0 and IN1 and select X. X measures the phase
   difference of IN0 and IN1. Y uses IN2 and IN3. XY averages the cross-spectrum
   of those two differences.
2. Set the local oscillator frequency for each connected input to the carrier
   frequency. Check that the carrier is present before interpreting the noise
   floor.
3. Start acquisition and let the average accumulate. Modulate just one input at 1 kHz.
   Look for a line at a 1 kHz offset. Modulation common to both inputs can cancel.

## Reference

- [Design and usage details](DESIGN.md)
- [Test guide](tests/README.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
