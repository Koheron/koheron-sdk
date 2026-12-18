# ZedBoard PicoBlaze processor

Runs PicoBlaze assembly programs from FPGA block RAM. The Python client
can replace the program without rebuilding the bitstream.

On the V1 image, run `picoblaze` from `http://<board-ip>/koheron/`.

```sh
# Optional build from source
make deploy CFG=examples/zedboard/picoblaze/config.mk HOST=192.168.1.100
```

## Test the adder

Install [opbasm](https://kevinpt.github.io/opbasm/). The script assembles 100
programs and checks that program `i` returns `2 + i`.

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

[FPGA](block_design.tcl) · [Configuration](config.mk)
