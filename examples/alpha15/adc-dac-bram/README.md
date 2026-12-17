# ALPHA15 ADC/DAC BRAM

Version 0.2.0 pairs the updated server with a new FPGA completion register.
Deploy the entire instrument ZIP to a V1 ALPHA15.

Each trigger records 32,768 samples on both inputs at 15 MS/s. The two
memories share an address counter. Acquisition starts at the next counter
wrap and takes about 2.18 ms, so the final write can occur up to 4.37 ms
after a trigger. The driver waits for the completion bit to toggle before
reading either memory. Clock reconfiguration waits for readout to finish.

Each `get_adc(channel)` call triggers a new capture. Reading channel 0 and
then channel 1 therefore returns data from two different acquisitions.
The Python client uses `get_adc_checked(channel)` when available. On a
20 ms timeout it consumes the complete reply, raises `RuntimeError` and
leaves the previous Python array unchanged. The legacy array RPC logs
the timeout and returns zeros. Manual triggers also wait for completion.

Run `bash fpga/cores/address_counter_v1_0/tests/run.sh` to simulate the shared BRAM
address counter, including the 15-bit ALPHA15 capture.

## Hardware loopback

Connect DAC0 to ADC0 and DAC1 to ADC1. The test drives distinct tones on
the two outputs and sweeps 12 frequencies on both ranges. It checks all
16 sections of each capture, including the first after each waveform
change, and flags residuals above 200 ADC codes. It clears both waveforms
and selects the 2.048 V range on exit. Set `LOOPBACK_REPEATS` to change the
default of 20 reads per frequency. `LOOPBACK_OUTPUT` selects the directory
for results and representative captures.

From the SDK root, substitute the board address for the example address.

```sh
make deploy CFG=examples/alpha15/adc-dac-bram/config.mk HOST=192.168.1.100
HOST=192.168.1.100 LOOPBACK_OUTPUT=tmp/tests/alpha15-bram \
    .venv/bin/python3 examples/alpha15/adc-dac-bram/validate_loopback.py
```
