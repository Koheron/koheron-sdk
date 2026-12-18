# ALPHA15 ADC0 recorder

Record a continuous 15 MS/s stream on your computer. Each sample includes a
sequence number so you can detect gaps even when the analog input is constant.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

Use a wired gigabit connection and a disk that can sustain 60 MB/s. Connect a
signal to ADC0 or leave the input idle for a transfer check.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha15/adc-stream-to-disk/config.mk HOST=192.168.1.100
```

## Record one second

Use a new filename. The recorder writes about 60 MB per second. The second
command checks the sample sequence for discontinuities.

```sh
make koheron_python
.venv/bin/python3 examples/alpha15/adc-stream-to-disk/record.py 192.168.1.100 capture.raw --seconds 1
.venv/bin/python3 examples/alpha15/adc-stream-to-disk/verify_sequence.py capture.raw
```

## Check the recording

Look for `PASS` and the number of consecutive samples. The FPGA numbers each
sample before transmission. The verifier checks the sequence even when that
counter wraps. A continuous sequence says the data arrived in order, even if
the analog input was quiet.

| Recording time | Approximate file size |
| --- | --- |
| 1 second | 60 MB |
| 1 minute | 3.6 GB |
| 10 minutes | 36 GB |

If the recorder stops with a `.partial` file, check disk throughput and the
Ethernet link before trying a longer run. For a bounded file, use the
[rolling recorder](DESIGN.md#keep-the-latest-60-seconds-on-disk).

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
