FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    g++-15 make pkg-config python3 python3-venv ca-certificates libmicrohttpd-dev libzip-dev libjson-c-dev \
    libsystemd-dev libunistring-dev fdisk systemd-journal-remote && rm -rf /var/lib/apt/lists/*
COPY python/requirements.txt /tmp/client-requirements.txt
RUN python3 -m venv /opt/client && /opt/client/bin/pip install --no-cache-dir -r /tmp/client-requirements.txt
ENV PATH="/opt/client/bin:${PATH}"
ENV NATIVE_API_BIN_DIR=tmp/native-api/amd64
CMD ["sh", "-ec", "make -j2 -f os/api/Makefile CXX=g++-15 BUILD_DIR=$NATIVE_API_BIN_DIR all journal-probe; python3 -m unittest discover -s os/api/tests -v; python3 -m unittest discover -s os/tests -p test_grow_rootfs.py -v; python3 -m unittest discover -s os/tests -p test_rootfs_settings_make.py -v; python3 -m unittest discover -s os/tests -p test_rootfs_overlay.py -v"]
