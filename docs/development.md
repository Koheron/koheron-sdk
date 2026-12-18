# SDK development

[SDK quick start](../README.md#quick-start) · [FPGA builds](../fpga/README.md) ·
[OS images](../os/README.md)

Run commands from the SDK root. Replace the example `CFG` with an instrument
for your board and `HOST` with the board's IP address or hostname.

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
and [OS settings](../os/README.md#settings). Use `VERBOSE=1` for build details.

## Make targets

Use `make list` to find the `CFG` for your board. `make help` lists targets.

| Command | Purpose |
| --- | --- |
| `make` or `make all` | Build the FPGA bitstream, server and web assets, then package the instrument ZIP. |
| `make fpga` | Build the selected Vivado bitstream. |
| `make timing` | Check routed FPGA timing. |
| `make block_design` | Open the Vivado block design interactively. |
| `make open_project` | Open the generated Vivado project. |
| `make server` | Compile the C++ TCP/WebSocket server. |
| `make web` | Build the instrument's TypeScript/CSS assets. |
| `make os` | Build boot files, kernel, device tree, instrument ZIP, management API and dashboard. |
| `make base-rootfs` | Build the base Ubuntu filesystem archive. |
| `make uboot` | Build the bootloader; select its release with `UBOOT_VERSION=...`. |
| `make image` | Build a bootable SD card image and release ZIP. |
| `make flash` | Write the local image or a [downloaded `RELEASE_ZIP`](../os/README.md#flashing-an-existing-image) to an SD card. |
| `make run` | Build, upload and start the instrument, then stream logs. |
| `make deploy` | Build, upload, check compatibility and wait for the instrument to start. |
| `make status HOST=...` | Read the V1 board's service, instrument and operation state. |
| `make logs HOST=...` | Return recent server logs across invocations; `LOG_LIMIT=100` by default. |
| `make info CFG=...` | Print resolved configuration, inputs, toolchains and artifact paths. |
| `make doctor TARGET=... [CFG=...]` | Check local requirements for the requested task. |
| `make check [CFG=...]` | Validate selected or all example configurations and run host regressions. |
| `make test CFG=... HOST=...` | Run the instrument's hardware test script. |
| `make validate CFG=...` | Validate `config.mk` and `memory.yml`. |
| `make copy CFG=... DEST=...` | Copy an instrument's sources and set its name from the destination directory. |
| `make list` or `make examples` | List example instruments. |
| `make clean CFG=...` | Remove only the selected instrument's cache. |
| `make clean_all` | Remove the selected `TMP` cache directory; no CFG needed. |

`status` and `logs` need no CFG or build tools. For image installation and board
presets, see [OS image builds](../os/README.md#building-and-flashing).

## Python client

The [koheron-py repository](https://github.com/Koheron/koheron-py) maintains
the client and the `koheron` CLI. Use Python 3.10 or later. Run
`make python_requirements` or its alias `make koheron_python` to install
the SDK dependencies, including the pinned client, in `.venv`.

For a separate environment that only needs the client, run
`python -m pip install koheron==1.0.0`. Set `HOST_PYTHON` to that interpreter
for `make status` and `make logs`. These commands also use the published package.
To run all examples, install `requirements.txt` from the SDK root instead.

The [shared example helpers](../examples/koheron_examples) implement
acknowledged DMA uploads and checked phase captures on top of the package.
Keep this directory alongside the board examples when running those scripts.

## Deployment and logs

```sh
make deploy CFG=examples/red-pitaya/fft/stemlab-125-14.mk HOST=192.168.1.100
make status HOST=192.168.1.100 FORMAT=json
make logs HOST=192.168.1.100
```

`deploy` checks board compatibility before activating the instrument.
If activation fails, the board [attempts to restore the previous installation](../os/api/README.md#installation-and-compatibility).

The 120-second deployment timeout starts after the build. A timed-out
operation may still be running on the board. Check `make status HOST=...`
before retrying. Status and logs default to 10 seconds. Set `TIMEOUT` in seconds.

`make logs` returns a finite snapshot with UTC timestamps. `LOG_LIMIT` accepts
1–2000 entries. `make run` streams logs over WebSocket and resumes
from the last cursor after a disconnect. If WebSocket is unavailable, it polls
over HTTP. Ctrl+C ends the stream and leaves the instrument running.
The [Python upload/run API](https://www.koheron.com/software-development-kit/documentation/v1/python-api/#upload-and-run-an-instrument)
also returns after deployment for scripts.

## Machine-readable output

`info`, `doctor`, `check`, `deploy`, `status` and `logs` accept `FORMAT=json`.
Successful stdout contains one JSON object with `schema_version: 1`.
Diagnostics and board commands include `ok` and return nonzero on failure;
deployment build output goes to stderr. JSON logs retain the original
microsecond timestamps and other entry fields.

## Diagnostics and tests

`doctor` checks local requirements for `all`, `web`, `server`, `fpga`, `image`,
`flash`, `os`, `uboot`, `api` or `check`. The default is `all`. Web/server checks skip
Xilinx tools. With CFG, it uses the same resolved settings as `info`, including
overrides such as `MEMORY_YML`.

`make check` validates all examples and runs Python and packaging checks plus OS,
FPGA, server and web build regressions. With CFG, it validates that configuration;
regressions use isolated fixtures. It uses existing host dependencies, without
synthesis or board access. Install missing Python dependencies with
`make python_requirements`.

`HOST_PYTHON=...` selects another prepared interpreter for inspection,
diagnostics, host checks and management commands.

`make test CFG=... HOST=...` runs the instrument’s `test.py` or `python/test.py`.
It does not build or deploy the instrument. Set `INSTRUMENT_TEST` to run a
different script. Check the [wiring instructions](../examples/README.md)
first, as some scripts drive the DACs.

[CI](../.github/workflows/ci.yml) runs `make check` and C++ client lifecycle
and protocol regressions.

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
