# ALPHA250 ADC/DAC with DMA

Play and record waveforms too long for on-chip memory. Direct memory access
(DMA) moves samples between the converters and board RAM. Use repeated starts to
measure the delay between DAC playback and ADC capture. The DAC pipeline adds
delay even when ADC acquisition starts on the trigger.

## Before you start

Use the [ALPHA250 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-dac-dma` under **Installed instruments**.

Connect DAC0 to ADC0 and DAC1 to ADC1. The check drives both outputs. Disconnect
other equipment from the outputs before running it.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first.

## Check the loopback

The script plays a low-level pseudorandom waveform and compares its delay across
300 starts per input. Look for a repeatable delay across all five windows. The
script ends by playing zeros.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha250/adc-dac-dma/validate_alignment.py
```

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/adc-dac-dma/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
