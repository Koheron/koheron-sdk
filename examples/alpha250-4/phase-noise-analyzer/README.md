# ALPHA250-4 phase-noise analyzer

Measure phase fluctuations that **differ between two paths**. For example,
split an oscillator into two branches and put an amplifier in one branch.
Subtracting the two phases suppresses the oscillator noise they share and
helps reveal noise added along the way.

| Trace | What it measures |
| --- | --- |
| X | Phase difference between IN0 and IN1 |
| Y | Phase difference between IN2 and IN3 |
| XY | Cross-spectrum of X and Y, for fluctuations common to both differences |

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first.
Use a stable source within the board’s input limits.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250-4/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

## Establish the baseline with two cables

1. Split a 10 MHz source between IN0 and IN1 using matched cables. Leave
   IN2 and IN3 unused for this measurement.
2. Open `http://<board-ip>/`, select **X** and set both local oscillators
   for the pair to 10 MHz. Verify that both inputs have a carrier.
3. Save the averaged trace as a reference. This is the residual noise of
   the two paths and the receiver.
4. Insert the device in one branch, checking its output level before
   reconnecting. Compare the new trace at the same offsets and bandwidth.

A modulation applied **before** the splitter can cancel in X. To check for
a line at 1 kHz, apply phase modulation at 1 kHz to just one branch. If the
baseline is high, check cable delay and carrier level on both inputs first.

## Reference

- [Design and usage details](DESIGN.md)
- [Test guide](tests/README.md)
- [Python examples](python/)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
