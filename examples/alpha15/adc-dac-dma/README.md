# ALPHA15 ADC/DAC DMA

Version 0.2.1 requires the matching FPGA design, server and Python client.
Run `make koheron_python` from the SDK root to update the client. Deploy
the instrument ZIP to a V1 board with the ALPHA15 DMA memory reservation.

## Capture

Both DACs play the **same waveform** at 240 MS/s. A full buffer contains
8,388,608 signed 16-bit samples (about 35 ms). A single ADC capture contains
4,194,304 samples at 15 MS/s (about 280 ms). Only the first part of the
capture overlaps playback. The first packed word starts with the first valid ADC
sample presented after the trigger. Earlier versions could include a
pre-trigger sample. The driver starts DAC playback separately, so the
trigger does not set a fixed delay between ADC capture and DAC playback.

After building the FPGA, run the shared simulation with the generated
ALPHA15 width converter. It checks all 32 clock positions in a two-sample
word at one valid conversion per 16 clocks.

```sh
bash examples/alpha250/adc-dac-dma/tests/run-alignment.sh alpha15
```

Use `select_adc_channel(0)` or `select_adc_channel(1)` for a single input.
Channel 3 combines the inputs. Call `set_operation(0)` for ADC0 minus ADC1
or `set_operation(1)` for ADC0 plus ADC1. The combined result is signed
19-bit. Each input is signed 18-bit.

Stop DMA before uploading. The Python client packs two DAC samples per
32-bit word and waits for acknowledgment of each 128 KiB chunk. Offsets
count words. Retry the whole waveform after an interrupted upload because
previous chunks can remain in RAM. Playback always reads the full 16 MiB,
so zero-pad shorter waveforms. The original `set_dac_data` RPC is limited
to 256 KiB and writes from offset zero.

Call `capture()` to start DMA, collect the samples and stop both channels.
The Python client checks both DMA channels for errors and waits up to two
seconds for completion before reading the buffer. Low-level clients using
`get_adc_data()` directly must first check that `wait_dma()` returns true.

## Hardware loopback

Connect DAC0 to ADC0 and DAC1 to ADC1. The test drives both outputs,
selects the 2.048 V input range and checks all 128 waveform chunks in
individual, difference and sum captures. Use matching cables. From the
SDK root, replace the example address with the board address.

```sh
make koheron_python
make deploy CFG=examples/alpha15/adc-dac-dma/config.mk HOST=192.168.1.100
HOST=192.168.1.100 .venv/bin/python3 examples/alpha15/adc-dac-dma/loopback.py
```

The test leaves DMA stopped, clears waveform RAM and selects ADC0.
The thresholds check signal routing and transfer integrity. They are
unsuitable for calibration.
