# Red Pitaya vector network analyzer

Measures forward transmission from 1 kHz to 50 MHz using a swept sine wave.
The browser displays magnitude, phase and group delay.

For thru calibration, connect OUT1 to IN1 with the measurement cables and select
**Record thru → Acquire thru**. Insert the device and select **Run sweep**.
Recalibrate after changing cables or sweep settings.

Web interface at `http://<board-ip>/`.

Original STEMlab 125-14 only.

## Deploy from source

```sh
make deploy CFG=examples/red-pitaya/vector-network-analyzer/stemlab-125-14.mk HOST=192.168.1.100
```

[Design](DESIGN.md) · [Validation](TESTING.md) · [FPGA](block_design.tcl) · [Configuration](stemlab-125-14.mk) · [DMA memory](../../README.md#dma-memory)
