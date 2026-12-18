# ALPHA250 network throughput

Times five 64 MiB ADC transfers over TCP, then plots median throughput
to Python (MiB/s) for payloads from 100 bytes to 128 MiB.

```sh
make deploy CFG=examples/alpha250/tests-network/config.mk HOST=192.168.1.100
```

## Benchmark

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha250/tests-network/test_throughput.py
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
