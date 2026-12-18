# Red Pitaya built-in self-test tests

## Local verification

```sh
make check CFG=examples/red-pitaya/bist/stemlab-125-14.mk
.venv/bin/python -m pytest -q examples/red-pitaya/bist/tests python/tests/test_client_timeout.py
g++ -std=c++23 -Wall -Wextra -Werror examples/red-pitaya/bist/tests/test_measurements.cpp -o /tmp/bist-measurements
/tmp/bist-measurements
g++ -std=c++23 -Wall -Wextra -Werror examples/red-pitaya/bist/tests/test_metadata.cpp -o /tmp/bist-metadata
/tmp/bist-metadata
g++ -std=c++23 -Wall -Wextra -Werror -pthread examples/red-pitaya/bist/tests/test_checkpoint.cpp -o /tmp/bist-checkpoint
/tmp/bist-checkpoint
g++ -std=c++23 -Wall -Wextra -Werror -pthread examples/red-pitaya/bist/tests/test_pacing.cpp -o /tmp/bist-pacing
/tmp/bist-pacing
g++ -std=c++23 -Wall -Wextra -Werror -pthread examples/red-pitaya/bist/tests/test_upload.cpp -o /tmp/bist-upload
/tmp/bist-upload
source /tools/Xilinx/2025.1/Vivado/settings64.sh
vivado -mode batch -source examples/red-pitaya/bist/tests/run_sim.tcl -tclargs tmp/bist-rtl
.venv/bin/python examples/red-pitaya/bist/tests/hardware_checks.py --host 192.168.1.84
.venv/bin/python examples/red-pitaya/bist/tests/recovery_checks.py --host 192.168.1.84
```

The RTL simulations check FIFO framing/data, baud timing, skewed AXI channel
arrival, IRQ masking, resets, loopback backpressure, packet boundaries, BRAM
upload addressing, atomic snapshots and capture overflow diagnostics. Routed
FPGA timing is enforced by the instrument configuration.

## Measured validation

BIST 1.4.0 / controlled workload 5 was measured on `192.168.1.84` on
2026-10-15 (Europe/Paris), with DAC0/ADC0 connected, channel 1 unconnected,
Ubuntu 26.04.1 / Linux 6.18.0-xilinx and the unchanged FPGA. Five alternating
pairs compared SDK `8ba70a79` with `e0872822` (move decoded value arguments),
using identical BIST source on both SDK revisions. Each upload case offered
200 requests per two-second window, with no observation traffic.

| Controlled RPC RTT | Baseline | Move arguments | Paired median change | 95% ratio interval | ±5% verdict |
| --- | ---: | ---: | ---: | --- | --- |
| Upload by value p50 | 1656 us | 1336 us | −20.1% | 0.756–0.819 | Improvement |
| Upload by value p95 | 1704 us | 1368 us | −19.7% | 0.746–0.825 | Improvement |
| Upload by const reference p50 | 1256 us | 1256 us | +1.3% | 0.926–1.029 | Inconclusive |
| Idle scalar p50 | 139 us | 139 us | 0.0% | 0.970–1.031 | Within tolerance |
| Mixed scalar p50 | 163 us | 163 us | 0.0% | 0.984–1.028 | Within tolerance |

Baseline/candidate columns are medians across runs; changes are medians of the
paired ratios. Intervals include worst-case histogram resolution. The scalar
controls used a separate five-pair comparison. All twenty comparison runs had
valid matched loads and functional PASS. Upload p99 was unavailable because
each case collected only 200 samples. The reference control was inconclusive;
the measured gain applies to this 128 KiB ownership-transfer workload.

The upload CLI profile passed in **7.343 s**, including report retrieval and
service restart/recovery. Thirty-two hardware acknowledgement checks covered
both endpoints and seeds, rejecting corruption at the first/middle/last word,
wrong seeds, short payloads and empty payloads. Invalid masks and concurrent
starts were rejected; upload cancellation completed in **53 ms**, retained an
incomplete report, and a subsequent health validation passed. Local validation
passed 151 host checks, 85 BIST/Python checks, five C++ helper checks and 57
socket/lifecycle checks. The ownership regression test fails on the baseline
SDK's extra vector copy and passes for TCP, Unix and WebSocket with the move
change. The production ARM build passed with warnings as errors.
The browser upload profile also passed on the baseline SDK in **5.543 s**
onboard, with 200/200 requests in both cases and zero observer calls; its JSON
download matched the RPC report exactly. The board was left on the baseline
SDK with BIST 1.4.0 after health and service-recovery validation.

BIST 1.3.0 / controlled workload 4 was measured on `192.168.1.84` on
2026-10-15 (Europe/Paris), on the same Ubuntu 26.04.1 / Linux 6.18.0-xilinx image
and unchanged FPGA as the workload-3 validation below. The four-case browser
run completed in **9.625 s** onboard, with 1200/1200 verified RPCs in each case,
1024/1024 memory batches and 512/512 DMA transactions where enabled, and zero
observer calls. The browser JSON matched the client report exactly. A service
restart retained the entire report unchanged. Invalid masks and concurrent
starts were rejected; cancellation during a mixed window completed in **63 ms**.
The existing health profile passed in 3.433 s onboard and 4.429 s through client
report retrieval and service recovery.

Five alternating pairs compared SDK `e941c90f` (rate tracking) with `40bd5150`
(rate tracking removed), using identical workload-4 source and FPGA. All loads
were valid; each idle+mixed suite took 5.570–5.585 s onboard.

| Controlled RPC RTT | Rate tracking | Removed | Paired median change | ±5% verdict |
| --- | ---: | ---: | ---: | --- |
| Idle p50 | 147 us | 137 us | −6.8% | Inconclusive |
| Mixed p50 | 173 us | 163 us | −5.8% | Inconclusive |

The resolution-expanded 95% ratio intervals were 0.918–0.960 and 0.917–0.957,
respectively. Both suggest lower median latency, while still crossing the 0.95
boundary for claiming a reduction beyond the configured 5% tolerance. p95/p99
RTT verdicts were also inconclusive. These controlled results do not reproduce
the apparent median-latency increase in the older saturation comparison.

A separate five-pair comparison of the **same package against itself** produced
0.0% paired median change in both cases, with both p50s within tolerance and no
improvement/regression verdicts among the 18 reported comparisons. Prebuilt
packages produced the first provisional pair after **16.6 s**; all five paired
measurements finished after **84.9 s**, before final restoration. Local
verification passed 151 host checks, 85 BIST/Python checks and four C++ helper
checks. Production ARM builds passed with warnings as errors. FPGA SHA256 remains
`6384e43ad9c4382d7ff485726805455dadedce0487f50d7bad8af6cea3229e86`.

BIST 1.2.0 / workload 3 was measured on `192.168.1.84` on 2026-10-14, with
DAC0/ADC0 connected and channel 1 unconnected. Two final cold-boot validations
of the committed instrument passed in **27.689 s** and **28.553 s**, including
report downloads and service recovery. The onboard suites took **3.431 s** and
**3.383 s**. Both reports contained all 33 required measurements, 18 headline
metrics, functional PASS and healthy storage. Their reference comparison was
compatible. The validated FPGA image is unchanged.

Five benchmark runs took 10.567–10.717 s onboard. Isolated DMA measured
494.1–495.0 MB/s; combined verified payload measured 5.243 MB/s including
preparation, verification and scheduling. Combined RPC measured 1829.5–2117.5
requests/s. UART retained approximately 91.58 kB/s aggregate with no integrity
errors. A sixth same-OS comparison crossed the combined RPC p95/p99 limits;
CPU throughput was classified noisy. Functional checks still passed. The DMA
comparison accounts for one-transfer resolution, so a single batch at the
window boundary does not become a regression. These results illustrate why
performance alerts are separate and should be repeated before diagnosing an
OS change.

The diagnostic profile passed all five injected failures and verified recovery,
taking 3.829 s onboard. SIGKILL during the combined workload restored an
interrupted report and recovered DMA/UART after overlay reload. Truncated
checkpoint fallback and rejection of two corrupt generations passed. Five
additional health runs passed with a maximum responsive ping of 3.73 ms;
incorrect channel-1 cable declaration failed only that analog check. Active
shutdown took 0.353 s and retained incomplete results.

Local verification passed 150 host checks, 67 BIST/Python checks and all three
C++23 helper checks. The instrument was built with GCC 15 and warnings as
errors. Browser verification covered metadata, profiles, separate performance
results and a JSON download exactly matching the client report, including the
64-bit checksum stored as a string.

The earlier BIST 1.1.0 / workload 2 completed a full reboot validation on 2026-10-14 in
28.325 s, including report download and service recovery. The onboard suite
took 3.494 s. Isolated DMA completed seven verified buffer generations at
493.0 MB/s; combined DMA completed four at 474.5 MB/s. The isolated RPC checks
verified 1992 ping replies and 1582 bulk replies. Duplex UART measured
91.586/91.583 kB/s aggregate, and DAC0/ADC0 measured a 52.12 dB
tone-to-residual ratio. All 31 measurements were present, with no failed checks.
The FPGA digest matches the original validated design.

Five additional live runs passed with a maximum responsive ping of 45.3 ms.
Missing-cable detection and shutdown during active transfers passed; stopping
took 0.964 s and retained the partial report. Local checks passed 149 host
tests, 52 BIST/Python checks and both C++ helper checks. Run metadata identifies
instrument `bist` 1.1.0, SDK 1.0, Ubuntu 26.04.1 LTS, kernel `6.18.0-xilinx`
and OS image build `20261010.144242.dc0ae370d0f7`.

The original BIST 1.0.0 / workload-1 evidence below is retained for reference;
comparison explicitly rejects it as a workload-2 baseline.
On 2026-10-14, board `192.168.1.84` (STEMlab 125-14 Gen1, Ubuntu 26.04.1,
Linux `6.18.0-xilinx`) completed run `1791936459949861` with all required
measurements present, 18 headline metrics and no failed checks. DAC0 was
connected to ADC0; channel 1 was explicitly skipped because it was unconnected.
The full reboot, validation and service-recovery sequence took 32.226 s.

| Measurement | Isolated | Combined load |
| --- | ---: | ---: |
| SG DMA payload throughput | 494.8 MB/s | 477.8 MB/s |
| Duplex UART aggregate throughput | 91.585 kB/s | 91.583 kB/s |
| UART request/reply median latency | 1424.6 us | 1429.4 us |
| Generated RPC throughput | 6628 requests/s | 251 requests/s |
| DMA/UART/RPC integrity errors | 0 | 0 |

Network and server readiness took 20.679 s and 20.691 s from the reboot request;
the server was ready at Linux uptime 11.928 s. The onboard suite took 4.884 s.
DAC0/ADC0 measured 4009 ADC codes peak, 50.48 dB tone-to-residual ratio, no
clipping and no capture FIFO loss. Controlled service restart took 0.516 s,
retained the report and recovered DMA and both UARTs. The browser's JSON
download matched the client report exactly.

Verification passed 147 host checks, 40 server socket/locking regressions,
measurement/client/overlay/timeout tests and both RTL simulations. Five
additional live runs passed; an intentionally incorrect channel-1 cable
declaration correctly failed only that analog check. Stopping during combined
transfers took 0.941 s, retained partial results and recovered the devices.
Routed timing passed at 125 MHz; the design uses 31.3% of LUTs and 10% of BRAM.
The board retains the report under `/var/lib/koheron/bist/1791936459949861/`.
