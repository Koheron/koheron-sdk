# ALPHA250-4 phase-noise analyzer

Measures phase differences across IN0–IN1 (X) and IN2–IN3 (Y) at 200 or
250 MS/s. XY is the cross-spectrum of X and Y.

Web interface at `http://<board-ip>/`.

```sh
make deploy CFG=examples/alpha250-4/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Tests](tests/README.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
