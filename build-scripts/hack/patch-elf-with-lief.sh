#!/bin/bash

set -ex

DIR=`realpath $(dirname "${0}")`
PRIME_DIRECTORY="${CRAFT_PRIME:-${DIR}/../../.prime}"

BASE="${1}"
BIN="${2}"
ARCH_TRIPLET="${3}"

# Note(ben): patchelf messes up the segments when patching the binary
# due to https://github.com/NixOS/patchelf/issues/446.
# Instead, we use a custom script based on LIEF to manually patch the rpath and interpreter.
echo "Patching ELF file: $BIN with LIEF"

# Install Python deps for LIEF patcher
# Due to LIEF only being available as usable binary wheels for
# amd64 and arm64, only support these architectures and riscv64.
if [ "$ARCH_TRIPLET" = "riscv64-linux-gnu" ]; then
    # The riscv64 wheel on PyPI needs glibc 2.38, which the build
    # environment does not have. The lief part builds LIEF instead.
    export PYTHONPATH="${CRAFT_STAGE}/lief-python${PYTHONPATH:+:${PYTHONPATH}}"
else
    pip3 install --require-hashes -r "$DIR/requirements.txt"
fi

if [ "$ARCH_TRIPLET" = "x86_64-linux-gnu" ]; then
    python3 $DIR/patchelf.py "$BIN" \
        --set-rpath /snap/$BASE/current/lib/x86_64-linux-gnu/ \
        --set-interpreter /snap/$BASE/current/lib64/ld-linux-x86-64.so.2
elif [ "$ARCH_TRIPLET" = "aarch64-linux-gnu" ]; then
    python3 $DIR/patchelf.py "$BIN" \
        --set-rpath /snap/$BASE/current/lib/aarch64-linux-gnu/ \
        --set-interpreter /snap/$BASE/current/lib/ld-linux-aarch64.so.1
elif [ "$ARCH_TRIPLET" = "riscv64-linux-gnu" ]; then
    python3 $DIR/patchelf.py "$BIN" \
        --set-rpath /snap/$BASE/current/lib/riscv64-linux-gnu/ \
        --set-interpreter /snap/$BASE/current/lib/ld-linux-riscv64-lp64d.so.1
else
    echo "Unsupported Architecture: $ARCH_TRIPLET"
    exit 1
fi

echo "==> LIEF patching $BIN complete"
mkdir -p "$PRIME_DIRECTORY/bin"
cp "$BIN" "$PRIME_DIRECTORY/bin/"
