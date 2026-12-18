# Kria KR260 startup test

Check that a standalone C++ instrument can load a bitstream, map memory and
report readiness. This is a starting point for a custom application that does
not need the RPC server.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board.
This instrument starts automatically with the default image.

## Check the heartbeat

Read a snapshot of the instrument log. The [program](main.cpp) writes `Server alive` once a second after initialization. This confirms that the main loop
runs. It does not test the PMOD serial ports.

From the SDK root, substitute your board’s address.

```sh
make logs HOST=192.168.1.100
```

## Build from source

To deploy local changes, run this from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/kria-kr260/test/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
