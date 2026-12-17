# FFT spectrum interface

Acquisition, view, units and plot actions share a compact toolbar above the
spectrum. Open **Preferences** on the right for peak markers, Exclude DC,
average/max hold, history settings and persistence. The shared PNA
DAC signal generator, captured-reference details, and expandable board monitoring
and precision I/O sit in a right-hand sidebar, following the PNA workspace.
Below 1100 px they stack beneath the plot. The plot fills the available height;
status and FPS have reserved space so live updates do not move the controls.

The generator reuses the two-channel DDS phase-modulator FPGA IP, ALPHA250
driver, transport adapter and widget used by the phase-noise analyzer. Each DAC
has output enable, carrier frequency, PM source/rate/depth, and **More** for
phase, duty, seed and restart. Outputs start muted; opening the page reads
settings without enabling a DAC. Edits preserve oscillator phase. Frequency
entry and selected-digit tuning follow the [shared widget](../../../web/phase-modulator/README.md).

The generator follows FFT's selected 200 or 250 MS/s clock. Changing the clock
preserves native oscillator words, so carrier and modulation frequencies scale
with it; readbacks and editor limits update to the new rate. The shared Python
client in `examples/alpha250/phase-modulator/phase_modulator.py` also works with
FFT. The legacy `FFT.set_dds_freq` RPC sets the shared generator's carrier while
preserving output-enable and PM settings; its control tuple reports the actual
DAC frequencies. Enable an output through `PhaseModulator` when scripting.

- **View** switches between Spectrum, Spectrogram and Density. All three share
  the frequency zoom. Drag to zoom horizontally in a history view; double-click
  or Reset restores the full span. History is retained while switching views.
- **Average · 1 s** overlays a green exponential average of linear PSD with a
  one-second time constant. **Max hold** overlays the highest received power
  in each bin in amber. Both include received frames skipped by browser paint.
- Open **Preferences** in the right sidebar to enable **Persistence**, which
  leaves fading trails of recent displayed live spectra. Set
  **Decay** from 0.25 to 5 seconds and **Intensity** from 5 to 50%; the newest
  curve stays bright and references, average and max hold stay sharp. Pause
  freezes the trails. **Clear trails** removes them without clearing received
  history or captures. Zoom, units, canvas resizing and acquisition changes
  clear trails to keep their coordinates valid. PNG includes persistence;
  CSV continues to export the raw current spectrum and selected overlays.
  Collapsing Preferences keeps persistence running; its heading shows when on.
- **Spectrogram** shows frequency against age, with the newest row at the top.
  The waterfall scrolls continuously with each received frame, including
  fractional time-row movement; pause freezes that position. Each 50 ms row holds the strongest received power in each bin. Missing time
  slots stay blank, including pauses and hidden-tab gaps.
- **Density** shows frequency against level. Its color is the fraction of
  received spectra at that level, with a logarithmic occurrence scale that
  makes rare events visible. PSD is quantized into 255 levels from −200 to
  +20 dBm/Hz (about 0.87 dB per level); values beyond that range clamp to its
  endpoints. Frequency bins merged into a display pixel use the largest
  occurrence count, preserving narrow signals.
- **History** selects 5, 15 or 30 seconds for either history view. **Auto level**
  sets the color range in Spectrogram and level axis in Density; turn it off
  to enter Low and High in the selected unit, shown beside the fields. Invalid
  edits remain visible for correction; Escape restores the accepted range.
  Dragging shows a cyan zoom preview, and a crosshair follows hover readings.
  Changing units restores Auto level. Hover readings update as data arrives
  and report the strongest contributor to the displayed heatmap cell. Empty
  density cells show “No occurrences.”
- **Clear history** resets both history views, average and max hold. Channel,
  window, sampling rate and reference clock changes also reset them. DDS
  changes retain history, so frequency changes remain visible. A captured
  reference is retained separately. An empty history shows a waiting message
  and disables history exports until spectra arrive. If paused, it prompts you
  to Resume. On touch screens, vertical gestures still scroll the page.
- **Peak in view** reports the strongest finite bin in the live trace within
  the visible frequency range. Drag to zoom; Reset restores the full span.
  **Exclude DC** skips the zero-frequency bin, leaving other bins unchanged.
- **Pause** freezes the displayed frame while acquisition continues. Unit
  changes, zoom and peak search still work on the retained samples.
- **Capture ref** adds the displayed live spectrum to the References panel.
  Keep up to eight captures, rename them, toggle their visibility, or remove
  them individually. **Recapture** updates one trace while keeping its name,
  color and visibility. **Undo** restores the last recapture, removal or clear;
  adding or loading a capture clears the Undo action. **Clear all** in the
  References panel removes the whole collection. Each capture
  retains its channel, sample rate, window correction, frequency grid and time;
  changing live settings or display units preserves earlier captures.
- **Save all** downloads the complete collection, including hidden traces,
  as a JSON file. **Load…** appends a saved collection from the same board
  model. Save before reloading or closing the page; references are held in the
  current browser session. Loading does not change hardware settings.
- **CSV** exports all bins, including those outside the zoomed view. When a
  reference is visible, its `Reference trace` section contains its name, capture
  time, settings and frequency grid. **PNG** exports the current view, visible
  references and their acquisition settings. Enabled average and max-hold traces also
  appear in spectrum CSV files. History PNG exports show the selected view;
  history CSV exports contain all frequency bins, time rows with explicit
  missing slots for Spectrogram, or per-level occurrence counts for Density.
  Spectrogram ages mark the younger edge of each visible interval, relative
  to the latest received spectrum. Partial rows at both ends are included;
  the final interval ends at the selected history duration. A 5-second export
  therefore has 100 rows at a time boundary or 101 between boundaries.
- Generator and precision DAC fields reuse the shared digit input. Click a digit
  and use the mouse wheel or arrow keys to tune its place value; typed values
  commit on Enter or leaving the field, and Escape cancels an edit. Precision
  DACs accept 0–2500 mV and display the returned setting. Invalid edits remain
  visible through telemetry updates and never reach the instrument.

Acquisition runs independently of drawing, targeting 60 spectra per second
with at most one request in flight. A dedicated worker polls independently of
UI work, timestamps replies at receipt, and transfers batches with acknowledgement
backpressure. At most 256 frames wait for a busy UI; older frames expire with their
original time gaps. Browsers without worker support use main-thread polling.
The newest spectrum is drawn up to 60 times per second, with a bounded timer
fallback when a visible window delays animation callbacks. The header counts
changed spectra displayed per second, excluding cached PSD replies. Hover over
it for the received-reply rate and drawing timings. Cached replies still enter
received history; redraws continue for history scrolling, average/max-hold
overlays, settings changes and resized axes. Pause or hiding the tab suspends host
requests and drawing; the FPGA continues acquiring. Drawing preserves the minimum
and maximum in each screen column, retains missing-data gaps, and returns to
all bins when zoomed in. Dense spectrum curves use short, overlapping canvas
strokes to keep deep noise
zooms responsive, including reference, average and max-hold overlays. Resizing
a paused spectrum refreshes the drawn reduction using its retained samples.
Board telemetry refreshes once per second; acquisition
controls continue to refresh four times per second. Captured references are
converted only on capture or unit changes. Measurements and exports retain
all FFT bins.

History describes spectra received by this browser, rather than continuous RF
capture. It retains at most 601 time rows (including the oldest partial row) and 2048 quantized spectra (30 seconds
at the target 60 Hz rate); older entries expire. Acquisition settings come from
the client's latest status, so this interface does not certify the exact FPGA
frame boundary of a hardware setting change.

Host regression instructions are in [tests/README.md](tests/README.md).

## Red Pitaya reuse

Both board configs include `web/fft/components.mk`. The shared `web/fft`
workspace owns the layout, lifecycle, acquisition controls, transport, spectrum,
history, exports and styling. Board adapters only decode their wire responses
and add hardware-specific controls. ALPHA250 adds clock selection and precision
I/O; Red Pitaya has a fixed 125 MS/s clock and identifies its board in exports.

Both use the same two-channel DDS/PM FPGA IP and shared PNA generator widget,
including output enable, all PM sources and selected-digit editors. Red Pitaya
uses its board-level `PhaseModulator` driver shared with PNA and the same signed
16-to-14-bit half-amplitude DAC scaling as PNA. Its outputs start muted; the
legacy `FFT.set_dds_freq` RPC changes the carrier without enabling output or
changing PM settings. Enable outputs explicitly through `PhaseModulator`.

The Red Pitaya implementation uses the shared FPGA PSD pipeline and C++ FFT
core with a 14-bit ADC at 125 MS/s, a 2048-point FFT and LUT butterflies to fit
the Zynq-7010. Its AXI control fabric runs at 125 MHz to meet timing with the DDS/PM hardware. The ALPHA250 configuration retains
its reference parameters and DSP butterflies.

## Python loopback sweeps

Start with both DACs muted. For the two direct loopback scripts, connect DAC0
to ADC0 and DAC1 to ADC1. The scripts drive one unmodulated DAC at a time.
Run from the SDK root with the Python SDK, NumPy and Matplotlib installed.
Replace the host address with your board's address.

```sh
export HOST=192.168.1.100
python3 examples/alpha250/fft/python/test_crosstalk_dac.py
python3 examples/alpha250/fft/python/test_distortion_dac_adc.py
```

The crosstalk file contains three rows with frequency in Hz, DAC0 leakage
into ADC1 in dB and DAC1 leakage into ADC0 in dB. These ratios include both
analog paths and the cabling. The distortion file contains frequency in Hz
and HD2 and HD3 in dBc for DAC0 to ADC0. The ADC-only scripts prompt for
different wiring, filters or termination.

Each sweep uses the current sample rate and rectangular window. It skips
frequencies whose fundamental or requested harmonics fall outside the FFT.
At 200 MS/s this excludes the 40 MHz filter point because HD3 is at 120 MHz.
Each driven measurement checks the strongest non-DC bin. The scripts mute
the tone before prompting for wiring changes and restore the original FFT
input, window and muted generator settings on exit. Keep the connection
open and avoid changing settings from another client during a sweep.
