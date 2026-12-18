# ALPHA15 ADC/DAC with DMA

Compare two copies of a waveform, or record their sum or difference. Direct
memory access (DMA) moves samples between the FPGA and board memory.
Both outputs play the **same** waveform, which makes the difference a useful
check for mismatched inputs.

| Path | Sample rate | Full buffer | Duration |
| --- | --- | --- | --- |
| DAC playback | 240 MS/s | 8,388,608 samples | 35 ms |
| ADC recording | 15 MS/s | 4,194,304 samples | 280 ms |

The waveform occupies only the first part of the recording. The two paths
start separately, so the first sample does not define a fixed playback delay.

## Before you start

Use the [ALPHA15 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-dac-dma` under **Installed instruments**.

Connect DAC0 to ADC0 and DAC1 to ADC1. The check drives both outputs. Disconnect
other equipment from the outputs before running it.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
If you use an older image with a reusable CMA pool, update the boot image first.

## Check the loopback

Use matching cables. The script selects the 2.048 V range and checks both
channels, their difference and their sum. It clears waveform memory and stops
DMA when it finishes.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha15/adc-dac-dma/loopback.py
```

## Read the four results

The script checks 128 sections of the waveform and prints a voltage range
for each selection. These are the targets used by the [test](loopback.py).

| Selection | Expected peak-to-peak voltage |
| --- | --- |
| ADC0 and ADC1 separately | 0.288 V each, within 15% |
| Difference | At most 0.050 V |
| Sum | 0.576 V, within 15% |

If both inputs pass but the difference is large, check cable lengths and
connections. A small delay between the copies leaves a residual even at equal
amplitudes. These checks verify routing and data transfer, not calibration.

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha15/adc-dac-dma/config.mk HOST=192.168.1.100
```

## Reference

- [Design and usage details](DESIGN.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
