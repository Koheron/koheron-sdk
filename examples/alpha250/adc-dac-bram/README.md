# ALPHA250 ADC/DAC with block RAM

Play two different waveforms and capture both inputs in FPGA block RAM
(BRAM). Each channel holds 65,536 samples. That gives **262 µs at 250 MS/s**
or **328 µs at 200 MS/s**. Choose the lower rate for a longer view of the
same event, or use [DMA](../adc-dac-dma/) for longer records.

## Before you start

Use the [ALPHA250 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-dac-bram` under **Installed instruments**.

Connect DAC0 to ADC0 and DAC1 to ADC1. The check drives both outputs. Disconnect
other equipment from the outputs before running it.

## Check both channels

The script verifies both inputs at 200 and 250 MS/s, including the first capture
after changing the waveform. A successful run confirms that both inputs see the
expected tones.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
mkdir -p tmp/tests
HOST=192.168.1.100 LOOPBACK_OUTPUT=tmp/tests/alpha250-bram \
  .venv/bin/python3 examples/alpha250/adc-dac-bram/validate_loopback.py
```

## Check the result

Look for `0 residual outliers` on the last line. The script fits a sine wave
to the data and counts samples too far from the fit. It uses different tones
on the two outputs, so swapping the cables can fail the test even when both
inputs show clean sine waves.

The [script](validate_loopback.py) saves `results.json` and selected NumPy
captures in `tmp/tests/alpha250-bram/`. To shorten the first run, add
`LOOPBACK_REPEATS=1` before `HOST=...`. The default is 20 reads per tone.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha250/adc-dac-bram/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
