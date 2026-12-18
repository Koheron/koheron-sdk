# ALPHA250 digital phase-locked loops

Track the phase of two input signals independently. Each loop compares its input
with a digital reference and filters the phase error. Route the correction to a
DAC to control an external oscillator.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board.

Keep the DACs disconnected from actuators while checking the settings. Opening
the page reads the current configuration. Routing and integrator changes take
effect immediately.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/alpha250/dpll/config.mk HOST=192.168.1.100
```

## Inspect a loop before closing feedback

Open `http://<board-ip>/` in a browser.

1. Open the signal diagram and select ADC0. Follow the path from the reference
   oscillator through the gains and integrators to the output.
2. Open the reference frequency editor. With feedback disconnected, set the
   reference to the nominal input frequency. Check the applied value in the
   diagram.
3. Inspect the gain signs and DAC routing before connecting an actuator. A gain
   of 0 dB means unity. Set the sign to zero to disable a gain (**Off**).

## Reference

- [Design and usage details](DESIGN.md)
- [Tests and build results](TESTING.md)
- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
