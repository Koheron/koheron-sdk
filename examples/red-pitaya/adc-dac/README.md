# Red Pitaya single ADC readings

Read both analog inputs from Python without capturing a waveform. This is a
small example of moving a pair of register values from the FPGA to a client.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/adc-dac/stemlab-125-14.mk HOST=192.168.1.100
```

## Read the inputs

The script prints `adc1` and `adc2` as raw codes. Change the DC level on IN1
within the selected input range and repeat the command. Compare the first value
between readings.

```sh
make test CFG=examples/red-pitaya/adc-dac/stemlab-125-14.mk HOST=192.168.1.100
```

## When to capture a waveform

These are two instantaneous readings. Calling the script repeatedly includes
network and software delays between readings. For evenly spaced samples of a
changing signal, use [waveform loopback](../adc-dac-bram/) or the
[decimator](../decimator/).

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
