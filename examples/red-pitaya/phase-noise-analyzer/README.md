# Red Pitaya phase-noise analyzer

Measure phase noise on one input at a time. A digital oscillator follows
the carrier frequency so the display can show much slower phase changes.
Use the built-in generator to check the scale with a known modulation.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board.
Open `http://<board-ip>/koheron/` and click **Run** next to
`phase-noise-analyzer` under **Installed instruments**.

The build command targets the original STEMlab 125-14. For Gen 2, use the
[selector for your model](../../README.md#red-pitaya).

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first.

## Check the scale with one cable

Set IN1 to the LV range. Check the output level and connect OUT1 to IN1.
The [loopback test](test.py) drives the first output and restores the previous
settings afterwards. Check that the output is muted before disconnecting it.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/red-pitaya/phase-noise-analyzer/test.py
```

The test compares an unmodulated carrier with sinusoidal phase modulation of
0.1 rad peak. The expected mean square phase is **0.005 rad²** because the
mean of a squared sine is one half. The test integrates the modulation line
and checks agreement within 5%. A single spectrum bin is a density, so its
height alone does not give this value.

For an external source, open `http://<board-ip>/`, select the connected input
and set its local oscillator to the carrier frequency. Read the horizontal
axis as offset from that frequency.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/red-pitaya/phase-noise-analyzer/stemlab-125-14.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
