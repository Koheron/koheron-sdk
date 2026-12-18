# ALPHA15 voltage-controlled oscillator

Convert changes in input voltage into changes in output frequency. Each ADC
controls a digital oscillator on its corresponding DAC. The offset sets the
frequency at zero input and the gain sets the sensitivity.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

The [example](test.py) selects an external reference clock and programs channel
0 with a 10 MHz offset and gain 4. Supply the reference before starting. The
output remains active when the script exits.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha15/vco/config.mk HOST=192.168.1.100
```

## Observe frequency changes

Connect a control voltage to ADC0 and monitor DAC0 with an oscilloscope. Run the
example and vary the input within the board ratings. The waveform period should
change.

```sh
make test CFG=examples/alpha15/vco/config.mk HOST=192.168.1.100
```

## Separate offset from sensitivity

Hold the control input near zero and measure the output frequency. Now apply
a small input step and record the frequency change. In [test.py](test.py),
change `gain = 4` to `gain = 5` and repeat. Each extra right shift halves
the input’s contribution to the oscillator frequency. The programmed offset
stays at 10 MHz.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
