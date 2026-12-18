# Red Pitaya built-in self-test

Runs CPU, DMA, memory, UART and analog loopback checks on the board.
The client saves the results in `tmp/bist-results/report.json`.

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/bist/stemlab-125-14.mk HOST=192.168.1.100
```

## Health check

This command skips reboot and analog loopback checks. Disconnect output loads.
The [full test](DESIGN.md#build-and-run) changes the boot instrument and reboots the board.

```sh
make koheron_python
.venv/bin/python3 examples/red-pitaya/bist/client.py --host 192.168.1.100 --no-reboot --analog-mask 0
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk)
