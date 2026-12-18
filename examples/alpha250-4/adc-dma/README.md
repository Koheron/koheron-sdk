# ALPHA250-4 four-channel DMA capture

Record four inputs simultaneously at 200 MS/s. Direct memory access (DMA) stores
the samples in board RAM. The default record holds 16 million samples per channel (80 ms).

## Before you start

Boot the [V1 image](../../README.md#v10-sd-images) for your board.

[Check DMA memory](../../README.md#dma-memory) on older or custom images.
Allow 128 MB per default capture plus space for the NumPy header.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/alpha250-4/adc-dma/config.mk HOST=192.168.1.100
```

## Check the capture without a source

Run the built-in counter pattern first. The client checks sample order across
DMA blocks. Then connect your signals and use the second command to save the
four channels. Choose a new output filename.

```sh
make koheron_python
.venv/bin/python3 examples/alpha250-4/adc-dma/test.py --host 192.168.1.100 --test-pattern
.venv/bin/python3 examples/alpha250-4/adc-dma/test.py --host 192.168.1.100 --output capture.npy
```

## Inspect the file

The first command should report `every pattern code verified`. This checks
the digital path. The second command records actual inputs. The NumPy file
has one row per sample time and columns IN0 through IN3, in raw signed codes.

```python
import numpy as np

samples = np.load("capture.npy", mmap_mode="r")
print(samples.shape)            # (16000000, 4) with the default length
first_us = samples[:200]        # 200 samples per microsecond
print(first_us.min(axis=0), first_us.max(axis=0))
```

The 80 ms record length is independent of the time needed to download it.
Use the same row index across columns to compare simultaneous readings.

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
