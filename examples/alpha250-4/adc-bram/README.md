# ALPHA250-4 four-channel block RAM capture

Capture a short waveform from all four inputs with a single trigger. Two banks
of FPGA block RAM hold the two input pairs. Use the same capture to compare
edges across channels.

## Before you start

Use the [ALPHA250-4 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-bram` under **Installed instruments**.

The [plotting example](test.py) selects the external reference clock. Connect a
suitable reference first. For a different clock configuration, adapt the example
before running it.

## Compare four traces

Apply a periodic signal to IN0. The example selects 250 MS/s and plots all four
traces. Split the same signal between two inputs to compare their timing. Press
Ctrl+C to finish.

From the SDK root, substitute your board’s address.

```sh
make test CFG=examples/alpha250-4/adc-bram/config.mk HOST=192.168.1.100
```

In [Python](adc_bram.py), trigger once, then call `get_adc(0)` and `get_adc(1)`
to read both pairs from that acquisition.

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250-4/adc-bram/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
