# Red Pitaya vector network analyzer

Live forward-transmission analyzer for the 125 MS/s Red Pitaya. It shares the
analyzer workspace, Flot plots, complex thru calibration, reference
controls, sweep planner, DMA capture and browser FFT processor. The board adapter
selects the fixed clock, signed 14-bit converters and physical connector labels.

Connect **OUT1 → device → IN1**. For calibration, remove the device, connect
**OUT1 directly to IN1**, and select **Record thru → Acquire thru**. Reinsert the
device with the same cables and settings, then select **Run sweep**. OUT2 stays
muted; OUT1 returns to zero after each chirp. Source level is digital dBFS and
does not specify calibrated output voltage or power.

The displayed span is **1 kHz–50 MHz**, with 51–2001 points and 20–250 ms chirps.
The broadest span requires at least the 100 ms preset. **Auto** uses 16 Mi samples
for 100 ms chirps (134.2 ms record, 32 MiB download, 7.45 Hz spacing), or 32 Mi
samples for 250 ms (268.4 ms, 64 MiB, 3.73 Hz). **Full** keeps the 64 Mi-sample
record at **536.871 ms**, with **1.86265 Hz** FFT spacing. The browser worker
uses the actual 14-bit DAC quantization when reconstructing the reference.
Downloads and desktop browser processing add to sweep time; the worker uses
approximately 96–384 MiB of memory, caches matching references and downloads
sixteen DMA packets per request. See the shared documentation for record-length
tradeoffs and timing readouts.

Build from the SDK root:

```sh
make doctor validate CFG=examples/red-pitaya/vector-network-analyzer/stemlab-125-14.mk
make -j8 CFG=examples/red-pitaya/vector-network-analyzer/stemlab-125-14.mk N_CPUS=8
make CFG=examples/red-pitaya/vector-network-analyzer/stemlab-125-14.mk HOST=192.168.1.84 run
```

Select `VIVADO_VERSION=2026.1` when using the development host's installed tools.
`make run` streams logs; Ctrl+C leaves the instrument running. The board needs a
V1 OS image with the 128 MiB DMA reservation at `0x18000000` marked `no-map`.
The package is `tmp/examples/red-pitaya/vector-network-analyzer/stemlab-125-14/vector-network-analyzer.zip`.

Open the board's root page for live operation. `?demo=1` explicitly selects
synthetic data. Sessions, calibrations and reference files are kept separate
between boards and between hardware and demo sources.

See the [shared analyzer documentation](../../../web/vector-network-analyzer/README.md)
for controls, calibration matching, exports, acquisition ownership and numerical
tests. Hardware acquisition checks establish that the DMA and browser processing
work; RF accuracy still requires a known loopback, attenuator/filter and cable
delay comparison against an independent instrument.
