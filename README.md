# Koheron SDK

Build and deploy FPGA instruments on Xilinx Zynq boards. Each instrument
packages the FPGA bitstream, C++ application and web interface in one ZIP.

[Instruments by board](examples/README.md) · [V1.0 SD images](examples/README.md#v10-sd-images) · [V1.0 release](https://github.com/Koheron/koheron-sdk/releases/tag/V1.0)

Boards ship with V0. For V1 instruments, [install a V1 image](os/README.md#flashing-an-existing-image).
For V0 projects, [stay on 0.x](#staying-on-0x) or [migrate to V1](MIGRATING.md).

## Quick start

On a V1 board, open `http://<board-ip>/` for the running instrument or
`http://<board-ip>/koheron/` to switch instruments, upload a ZIP or view logs.

## Requirements

Prebuilt images need no FPGA tools. For source builds, the reference host is
Ubuntu 24.04 with Vivado/Vitis 2025.1. Install the Xilinx tools, board files
and licenses separately. From the SDK root, run `make setup` to install host
dependencies, the Python environment, Docker and the build images.

## Build an SD image

```sh
./build.sh --list
./build.sh alpha250
```

The [ALPHA250 preset](boards/alpha250/build_image.conf) writes
`tmp/examples/alpha250/fft/alpha250-fft.zip`. See [flashing instructions](os/README.md#flashing-an-existing-image).

## Working on instruments

`CFG` selects the instrument and board. `HOST` is the board address.
Replace `192.168.1.100` with the address of your ALPHA250.

```sh
make deploy CFG=examples/alpha250/fft/config.mk HOST=192.168.1.100
```

| Command | Effect |
| --- | --- |
| `make deploy CFG=… HOST=…` | Build, upload and wait for startup. |
| `make run CFG=… HOST=…` | Build, upload, start and stream logs. Ctrl+C ends the stream. |
| `make logs HOST=…` | Read recent logs without redeploying. |

## Python examples

The examples use Python 3.10+ and [koheron 1.0.0](https://pypi.org/project/koheron/1.0.0/).
If you skipped `make setup` or used the former bundled client, run
`make koheron_python` to install the dependencies in `.venv`.

Run scripts with `.venv/bin/python`. See [Python client](docs/development.md#python-client)
for a client-only installation.

## Documentation

- [V1.0 release notes](RELEASE_NOTES.md) and [hardware validation](VALIDATION.md)
- [Development commands](docs/development.md) and [build compilers](docker/README.md)
- [FPGA builds and timing](fpga/README.md)
- [SD images](os/README.md) and [board management API](os/api/README.md)
- [STEMlab 125-14 board variants](boards/red-pitaya/README.md)

## Staying on 0.x

Use the [`master` branch](https://github.com/Koheron/koheron-sdk/tree/master)
with the V0 image supplied with your board. Follow the
[V0 documentation](https://www.koheron.com/software-development-kit/documentation/)
and use `CONFIG=.../config.yml`. [V0 images](https://www.koheron.com/software-development-kit/documentation/ubuntu-zynq/)
remain available; [V0.24](https://github.com/Koheron/koheron-sdk/releases/tag/V0.24)
provides a fixed SDK revision.

## Acknowledgments

This project started as a fork of
[red-pitaya-notes](https://github.com/pavel-demin/red-pitaya-notes).
