# ALPHA15 voltage-controlled oscillator

Convert changes in input voltage into changes in output frequency. Each ADC
controls a digital oscillator on its corresponding DAC. The offset sets the
frequency at zero input and the gain sets the sensitivity.

## Before you start

Boot the [V1 image](../../README.md#v10-sd-images) for your board.

Connect a 10 MHz external reference or change `driver.set_reference_clock(0)`
to `driver.set_reference_clock(2)` in [test.py](test.py) for the onboard oscillator.
DAC0 stays active after the script exits.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), replace `192.168.1.100` with your board’s IP.

```sh
make deploy CFG=examples/alpha15/vco/config.mk HOST=192.168.1.100
```

## Observe frequency changes

Monitor DAC0 with an oscilloscope. With ADC0 near zero, the example sets
a 10 MHz carrier (100 ns period) and gain 4. A small change in ADC0 voltage
should change the period.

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
