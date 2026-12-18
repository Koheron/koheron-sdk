# ALPHA15 decimator tests

## FPGA regression

From the repository root with Vivado on the path, run

```sh
make xpr CFG=examples/alpha15/decimator/config.mk
bash examples/alpha15/decimator/tests/run.sh
```

XSim checks the generated CIC at the instrument rate and tests the FIFO
adapter independently at both signed limits. These tests do not require a board.
