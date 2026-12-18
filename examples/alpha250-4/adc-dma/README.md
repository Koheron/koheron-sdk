# ALPHA250-4 four-channel DMA capture

Record four inputs simultaneously at 200 MS/s. Direct memory access (DMA) stores
the samples in board RAM. The default 16 million samples per channel cover 80
ms, useful for signals that change too slowly for a short block RAM capture.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

This instrument needs [reserved DMA memory](../../../os/tests/dma-reservation/README.md).
On older images with a reusable CMA pool, update the boot image first.
Follow the [boot memory
checks](DESIGN.md#boot-image-and-dma-memory) before deploying. Allow at least
128 MB per file.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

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

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
