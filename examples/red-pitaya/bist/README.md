# Red Pitaya built-in self-test

Check board health and collect repeatable performance measurements. The board
runs CPU, memory, DMA and serial workloads locally so network transfer speed has
less influence on the results.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

Use a dedicated test board. Disconnect external loads from the outputs. The test
can drive outputs and restart the instrument service. The [full
procedure](DESIGN.md#build-and-run) also changes the boot instrument and reboots
the board.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/bist/stemlab-125-14.mk HOST=192.168.1.100
```

## Run a first health check

The command skips the reboot and marks both analog inputs as unconnected. Open
the board page for the scorecard or inspect the report under `tmp/bist-results`.
Skipped loopbacks do not establish analog performance.

```sh
make koheron_python
.venv/bin/python3 examples/red-pitaya/bist/client.py --host 192.168.1.100 --no-reboot --analog-mask 0
```

## Read the report

Start with `tmp/bist-results/report.json`. Check the run state and the
individual metrics before comparing speeds. A completed run can still
contain a failed check. To include a cable loopback, follow the
[analog mask instructions](DESIGN.md#build-and-run) for the connected inputs.

## Reference

- [Design and usage details](DESIGN.md)
- [Test procedures and results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
