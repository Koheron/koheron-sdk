# ALPHA250 ADC/DAC with DMA

Stream a waveform from board memory to the DACs and record a selected ADC
back into memory. Direct memory access (DMA) lets you use longer waveforms
than [block RAM](../adc-dac-bram/). This experiment measures how consistently
the ADC record lines up with playback after each restart.

## Before you start

Use the [ALPHA250 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-dac-dma` under **Installed instruments**.

Connect DAC0 to ADC0 and DAC1 to ADC1. The check drives both outputs. Disconnect
other equipment from the outputs before running it.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first.

## Check the loopback

The script plays a low-level pseudorandom waveform and compares its delay across
300 starts per input. Look for a repeatable delay across all five windows. The
script ends by playing zeros.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha250/adc-dac-dma/validate_alignment.py
```

## Read the delay histogram

Each key is a delay in samples. Its value counts how many captures had that
delay. For example, `{24: 300}` means all 300 captures aligned at sample 24.
The exact delay depends on the signal path. Each input should have **one key**
with count 300.

- **Weak correlation** means the expected pattern was hard to find. Check
  that the cables connect each output to its matching input.
- **Delay changed within a capture** means the five parts of one record
  disagree. A constant cable delay would shift all five together.
- **Delay changed between captures** means separate starts produced different
  alignments. Keep the two printed histograms when reporting the issue.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha250/adc-dac-dma/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
