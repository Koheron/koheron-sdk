# Kria KR260 startup test

Standalone C++ instrument without an RPC server. After loading the bitstream
and mapping memory, [main.cpp](main.cpp) logs `Server alive` once a second.

Starts by default on the V1 image.

## Deploy from source

```sh
make deploy CFG=examples/kria-kr260/test/config.mk HOST=192.168.1.100
```

## Read the log

```sh
make logs HOST=192.168.1.100
```

[FPGA](block_design.tcl) · [Configuration](config.mk)
