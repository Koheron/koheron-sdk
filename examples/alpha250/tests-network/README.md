# ALPHA250 network throughput

Measure how quickly a Python client can download data from the board. The
benchmark requests vectors of increasing size, so you can see when per-request
overhead stops dominating transfer time.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

No analog connections are needed. The test generates network traffic and opens a
Matplotlib window.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/tests-network/config.mk HOST=192.168.1.100
```

## Measure throughput

Run the benchmark over a wired network. It prints median transfer rates in MiB/s
and plots them against payload size. Compare the large transfers with the
smaller requests to choose a block size for your application.

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha250/tests-network/test_throughput.py
```

## Choose a transfer size

The first five `recv_only` lines time a fixed 64 MiB ADC transfer. The
second test requests vectors from 100 bytes to 128 MiB. On the plot, follow
the median curve from left to right. The smallest block near the plateau
usually gives a good starting point for streaming.

For example, at 100 MiB/s a 1 MiB block takes about 10 ms to transfer.
Doubling the block size at the same rate doubles the wait for a complete
block. This measures delivery to Python, independently of the ADC clock.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
