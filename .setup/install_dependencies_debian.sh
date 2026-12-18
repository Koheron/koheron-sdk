#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=${DEBIAN_FRONTEND:-noninteractive}

apt-get update
# On Ubuntu 26.04, qemu-user-binfmt installs qemu-user and registers ARM executables.
qemu_package=qemu-user-static
if ! apt-cache show qemu-user-static 2>/dev/null | grep '^Package:' >/dev/null; then
    qemu_package=qemu-user-binfmt
fi
apt-get install -y acl curl patch rsync python3-venv "$qemu_package" tcl zip udisks2 eject
