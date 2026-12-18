# ALPHA250-4 four-channel block RAM capture

Compare the arrival time of an event on four inputs. One trigger records
65,536 samples per input in FPGA block RAM (BRAM). At 250 MS/s the record
covers **262 µs** and adjacent samples are **4 ns** apart. For a longer
record, use [four-channel DMA](../adc-dma/).

## Before you start

Use the [ALPHA250-4 V1.0 image](../../README.md#v10-sd-images).
Open `http://<board-ip>/koheron/` and click **Run** next to
`adc-bram` under **Installed instruments**.

The [plotting example](test.py) expects an external 10 MHz reference.
To use the onboard oscillator, change `driver.set_reference_clock(0)` to
`driver.set_reference_clock(2)` in `test.py`.

## Compare four traces

Apply a periodic signal to IN0. The example selects 250 MS/s and plots all four
traces. Split the same signal between two inputs to compare their timing. Press
Ctrl+C to finish.

Replace `192.168.1.100` with your board’s IP.

```sh
make test CFG=examples/alpha250-4/adc-bram/config.mk HOST=192.168.1.100
```

## Read all four inputs from one trigger

The [Python driver](adc_bram.py) reads **pairs**. Both rows of each array
come from a single bank of memory.

| Read after triggering | First row | Second row |
| --- | --- | --- |
| `driver.get_adc(0)` | IN0 in `driver.adc0[0]` | IN1 in `driver.adc0[1]` |
| `driver.get_adc(1)` | IN2 in `driver.adc1[0]` | IN3 in `driver.adc1[1]` |

Trigger once, wait for the capture to finish, then read both banks. A second
trigger between the reads replaces the event you are trying to compare.

## Build from source

Deploy local changes from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/alpha250-4/adc-bram/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
