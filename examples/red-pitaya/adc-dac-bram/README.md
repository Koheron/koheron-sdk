# Red Pitaya waveform loopback

Play two periodic waveforms from FPGA block RAM and plot both inputs. The
example generates a cosine and a sine at the same frequency, making the relative
phase easy to see.

## Before you start

Use a [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your
board. The command below targets the original STEMlab 125-14.

The example drives both outputs. Connect OUT1 to IN1 and OUT2 to IN2. Check both
input ranges before starting.

## Deploy the instrument

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/red-pitaya/adc-dac-bram/stemlab-125-14.mk HOST=192.168.1.100
```

## Compare the traces

Look for two traces of the same period offset by about a quarter cycle. Press
Ctrl+C to stop the plot. Stopping the client does not guarantee that the DACs
are muted.

```sh
make test CFG=examples/red-pitaya/adc-dac-bram/stemlab-125-14.mk HOST=192.168.1.100
```

## Read the time axis

Each trace contains **16,384 samples** at **125 MS/s**, or 131.072 µs.
The script generates ten periods per buffer. Zoom in on the two traces.
Compare the rising zero crossings on the two traces. A quarter period
corresponds to about **3.28 µs**. Cable delays can shift the measured gap.

If the peaks look flat, check the input ranges. The script sets `amp_mod`
to 0.99, close to full scale. Reduce it in [test.py](test.py) before repeating
the measurement.

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](stemlab-125-14.mk)
