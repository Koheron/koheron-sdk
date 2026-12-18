# ALPHA15 ADC/DAC with block RAM

Play a waveform and capture 32,768 samples per input. The FPGA keeps these short
records in on-chip block RAM (BRAM). Use this instrument to compare the two
channels or inspect a waveform without a long DMA transfer.

## Before you start

Use the [ALPHA15 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-dac-bram` under **Installed instruments**.

Connect DAC0 to ADC0 and DAC1 to ADC1. The check drives both outputs. Disconnect
other equipment from the outputs before running it.

## Check both channels

The script sweeps 12 tones on both input ranges and checks the first capture
after each waveform change. A successful run confirms that both inputs see the
expected tones.

For your own measurements, remember that each `get_adc(channel)` call triggers
a new capture. Two successive calls read different acquisitions.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
mkdir -p tmp/tests
HOST=192.168.1.100 LOOPBACK_OUTPUT=tmp/tests/alpha15-bram \
  .venv/bin/python3 examples/alpha15/adc-dac-bram/validate_loopback.py
```

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha15/adc-dac-bram/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
