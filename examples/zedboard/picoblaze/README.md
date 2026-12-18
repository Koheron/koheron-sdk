# ZedBoard PicoBlaze processor

Load small assembly programs into a processor implemented in the FPGA. The
example changes the program in block RAM without rebuilding the bitstream.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board.
Open `http://<board-ip>/koheron/` and click **Run** next to
 `picoblaze` under **Installed instruments**.

Install the [Open PicoBlaze Assembler](https://kevinpt.github.io/opbasm/) and
make sure `opbasm` is on your PATH.

## Check the adder

The script assembles 100 short programs and checks that program number i adds i
to the input value 2. Expect pairs from `0 2` to `99 101`. It writes `test.psm`
and `test.hex` in the working directory. Run from a directory without files of
those names.

From the SDK root, substitute your board’s address.

```sh
make koheron_python
PATH="$PWD/.venv/bin:$PATH" make test CFG=examples/zedboard/picoblaze/config.mk HOST=192.168.1.100
```

## Optional source build

From the [SDK root](../../../README.md#requirements), use your board’s IP address.

```sh
make deploy CFG=examples/zedboard/picoblaze/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
