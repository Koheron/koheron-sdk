# ALPHA250 network throughput

Measures TCP throughput from the board to Python. The benchmark times five
64 MiB ADC transfers, then requests vectors from 100 bytes to 128 MiB and
plots median throughput in MiB/s against payload size.

## Deploy from source

```sh
make deploy CFG=examples/alpha250/tests-network/config.mk HOST=192.168.1.100
```

## Benchmark

```sh
make koheron_python
HOST=192.168.1.100 .venv/bin/python3 examples/alpha250/tests-network/test_throughput.py
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
