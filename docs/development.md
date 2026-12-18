# SDK development

[SDK quick start](../README.md#quick-start) · [FPGA builds](../fpga/README.md) ·
[OS images](../os/README.md)

Run commands from the SDK root. Use `make list` (alias `make examples`) to find
your instrument’s `CFG`. Set `HOST` to the board’s IP address or hostname.

## Configuration

`CFG` points to the instrument makefile. Most boards use `config.mk`.
[Red Pitaya](../boards/red-pitaya/README.md) uses a model-specific file such as
`stemlab-125-14.mk`. The makefile selects the board, FPGA cores, constraints,
drivers and web assets. The SDK generates Tcl, C++ and device-tree definitions
from the registers, memory map and parameters in `memory.yml`.

```sh
make info CFG=examples/alpha250/fft/config.mk FORMAT=json
```

Under `settings`, `INSTRUMENT_ZIP` is the deployment archive and `RELEASE_ZIP`
is the SD image archive. `make info` resolves paths without building either file.

`SDK_PATH` is the SDK root. `PROJECT_PATH` contains the selected makefile.
Equivalent paths share a cache. External projects use `tmp/.external/<path-hash>`.

Vivado/Vitis default to `/tools/Xilinx/2025.1`. Set `VIVADO_VERSION=2026.1`
for an installation under `/tools/Xilinx/2026.1`, or specify `VIVADO_PATH`
and `VITIS_PATH` separately. See [compiler settings](../docker/README.md)
and [OS settings](../os/README.md#settings).

## Make targets

`make help` lists all targets. Build an instrument with `make CFG=...` or
`make all CFG=...`. Add `VERBOSE=1` for build details.

| Target | Result |
| --- | --- |
| `fpga`, `server`, `web` | Build the bitstream, C++ server or TypeScript/CSS assets separately |
| `timing` | Check routed FPGA timing |
| `block_design`, `open_project` | Open the block design or project in Vivado |
| `validate` | Check the instrument makefile and `memory.yml` |
| `clean CFG=...`, `clean_all` | Delete the selected instrument’s cache or the entire `TMP` directory |
| `base-rootfs` | Build the Ubuntu filesystem archive |
| `uboot` | Build the bootloader selected by `UBOOT_VERSION` |
| `os` | Build boot files, kernel, device tree, instrument ZIP, management API and dashboard |
| `image` | Build a bootable SD image and release ZIP |
| `flash` | Write a local image or [downloaded release ZIP](../os/README.md#flashing-an-existing-image) to an SD card |

See [OS image builds](../os/README.md#building-and-flashing) for board presets.

## Python client

With Python 3.10+, `make python_requirements` (alias `make koheron_python`)
installs `requirements.txt` in `.venv`, including the pinned [client and CLI](https://github.com/Koheron/koheron-py).
For the client alone, run `python -m pip install koheron==1.0.0`.

Set `HOST_PYTHON` to use another interpreter for inspection, host checks and
board management. DMA uploads and phase captures also need the
[shared helpers](../examples/koheron_examples) alongside the board examples.

## Deployment and logs

```sh
make deploy CFG=examples/red-pitaya/fft/stemlab-125-14.mk HOST=192.168.1.100
make status HOST=192.168.1.100 FORMAT=json
make logs HOST=192.168.1.100
```

`make deploy` builds and uploads the instrument, checks compatibility and waits
for startup. If activation fails, the board [attempts rollback](../os/api/README.md#installation-and-compatibility).
The 120-second timeout starts after the build. **Check status before retrying**
because activation may still be running.

`status` and `logs` need no CFG or build tools. Both default to a 10-second
timeout. Override any timeout with `TIMEOUT` in seconds.

- `make logs` returns the last 100 entries in UTC (`LOG_LIMIT=1` to `2000`).
- `make run` deploys and streams logs over WebSocket with HTTP fallback.
  It resumes from the last cursor after disconnects. Ctrl+C stops streaming
  and leaves the instrument running.
- The [Python API](https://www.koheron.com/software-development-kit/documentation/v1/python-api/#upload-and-run-an-instrument)
  returns after deployment.

## Machine-readable output

`info`, `doctor`, `check`, `deploy`, `status` and `logs` accept `FORMAT=json`.
Successful stdout contains one JSON object with `schema_version: 1`.
Diagnostics and board commands include `ok` and return nonzero on failure;
deployment build output goes to stderr. JSON logs retain the original
microsecond timestamps and other entry fields.

## Diagnostics and tests

`make doctor TARGET=... [CFG=...]` checks dependencies for `all` (default),
`web`, `server`, `fpga`, `image`, `flash`, `os`, `uboot`, `api` or `check`.
Web and server checks skip Xilinx tools. With CFG, `doctor` resolves the same
overrides as `info`, including `MEMORY_YML`.

`make check [CFG=...]` validates one configuration or all examples and runs
isolated Python, packaging, OS, FPGA, server and web regressions without
synthesis or hardware. [CI](../.github/workflows/ci.yml) also tests the C++ client
lifecycle and protocol.

`make test CFG=... HOST=...` runs `test.py` or `python/test.py` against an
already deployed instrument. Override the script with `INSTRUMENT_TEST`.
Check [wiring](../examples/README.md) first. Some scripts drive the DACs.

## Creating a new instrument

```sh
make copy CFG=examples/alpha250/fft/config.mk DEST=examples/alpha250/my-instrument
make validate CFG=examples/alpha250/my-instrument/config.mk
make -j CFG=examples/alpha250/my-instrument/config.mk
```

`copy` sets `NAME := my-instrument` and preserves the board, version, drivers
and shared references. It does not rewrite the API class or client names such
as `connect(host, 'fft')`.

## Instrument packages

For ALPHA250 FFT, `make all` writes `tmp/examples/alpha250/fft/fft.zip` and
copies it to `tmp/alpha250/instruments/fft.zip`. The ZIP includes these files.

- The FPGA Manager bitstream (`.bit.bin`) and device-tree overlay (`pl.dtbo`).
- The original Vivado bitstream (`.bit`) for reference.
- The compiled application (`serverd`) and, for RPC servers, driver metadata (`drivers.json`).
- Built web assets.
- A `version` file and `instrument.json` identifying board, architecture, SDK
  commit and runtime requirements for deployment preflight.

ZIP names use letters, digits, dots, underscores and hyphens, without a leading
or trailing dot or underscore. Deployment checks local identity and metadata
size before contacting the board; preflight verifies compatibility and payloads.

## Repository layout

```text
boards/    # Board definitions, boot components and helper makefiles
docker/    # Reproducible Docker builders
examples/  # Reference instruments with config.mk and memory.yml
fpga/      # FPGA cores, IP, Tcl helpers and build logic
os/        # Linux images, board management runtime and web pages
python/    # SDK build tools, deployment helper and tests
server/    # C++ server, drivers and build rules
web/       # Shared instrument UI components
```
