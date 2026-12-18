# ZedBoard PicoBlaze processor

Load small assembly programs into a processor implemented in the FPGA. The
example changes the program in block RAM without rebuilding the bitstream.

## Before you start

Use the [V1 OS image](../../../os/README.md#flashing-an-existing-image) for your board.
Open `http://<board-ip>/koheron/` and click **Run** next to
`picoblaze` under **Installed instruments**.

Install the [Open PicoBlaze Assembler](https://kevinpt.github.io/opbasm/).
Run `opbasm --help` to verify that the shell can find it.

## Check the adder

Each program reads the input value 2, adds a constant and writes the result
back. The script assembles 100 programs, one for each constant from 0 to 99.
It writes `test.psm` and `test.hex` in the current directory. Use a temporary
directory so existing files are left untouched.

```sh
make koheron_python
sdk=$PWD
work=$(mktemp -d)
(
  cd "$work" || exit 1
  PATH="$sdk/.venv/bin:$PATH" HOST=192.168.1.100 \
    "$sdk/.venv/bin/python3" "$sdk/examples/zedboard/picoblaze/test.py"
)
```

The first column is the constant and the second is the processor output.
Expect `0 2`, `1 3`, …, `99 101`. If no hex file appears, check that
`opbasm` is available before investigating board communication.

## Build from source

Deploy local changes from the [SDK root](../../../README.md#requirements).

```sh
make deploy CFG=examples/zedboard/picoblaze/config.mk HOST=192.168.1.100
```

## Reference

- [FPGA design](block_design.tcl)
- [Configuration](config.mk)
