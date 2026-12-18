# ALPHA250-4 phase-noise analyzer

Measures phase differences between pairs of RF inputs at 200 or 250 MS/s.

| Trace | Quantity |
| --- | --- |
| X | Phase difference between IN0 and IN1 |
| Y | Phase difference between IN2 and IN3 |
| XY | Cross-spectrum of X and Y |

Web interface at `http://<board-ip>/`.

## Deploy from source

```sh
make deploy CFG=examples/alpha250-4/phase-noise-analyzer/config.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Tests](tests/README.md) · [Python](python/) · [FPGA](block_design.tcl) · [Configuration](config.mk) · [DMA memory](../../README.md#dma-memory)
