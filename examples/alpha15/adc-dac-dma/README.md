# ALPHA15 ADC/DAC with DMA

Play and record waveforms too long for on-chip memory. Direct memory access
(DMA) moves samples between the converters and board RAM. Both DACs play the
same waveform at 240 MS/s. One capture contains 4,194,304 samples at 15 MS/s.
Playback ends before the capture does.

## Before you start

Use the [ALPHA15 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-dac-dma` under **Installed instruments**.

Connect DAC0 to ADC0 and DAC1 to ADC1. The check drives both outputs. Disconnect
other equipment from the outputs before running it.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first.

## Check the loopback

Use matching cables. The script selects the 2.048 V range and checks both
channels, their difference and their sum. It clears waveform memory and stops
DMA when it finishes.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha15/adc-dac-dma/loopback.py
```

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha15/adc-dac-dma/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
