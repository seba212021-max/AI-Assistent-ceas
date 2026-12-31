#!/bin/bash
# Aduce llama.cpp la versiunea fixată și face Vendor/MotorLLM.xcframework (watchOS arm64: ceas și simulator).
set -euo pipefail
cd "$(dirname "$0")/.."; R="$PWD"
TAG=$(sed -n 1p Native/llama.versiune); SHA=$(sed -n 2p Native/llama.versiune); L="$R/build/llama.cpp"
if [ "$(git -C "$L" rev-parse HEAD 2>/dev/null)" != "$SHA" ]; then
  rm -rf "$L"; git clone -q --depth 1 --branch "$TAG" https://github.com/ggml-org/llama.cpp "$L"
  [ "$(git -C "$L" rev-parse HEAD)" = "$SHA" ] || { echo "llama.cpp $TAG nu mai arată spre $SHA"; exit 1; }
fi
[ "${1:-}" = doar-sursa ] && exit 0
arhiva() { # arhiva <sdk> <arch-flags>
  local B="$R/build/motor-$1"
  # A16 e nucleul din S9/S10: are dotprod, fp16 și i8mm; aplicația verifică la pornire că există
  cmake -S Native -B "$B" -G "Unix Makefiles" -DCMAKE_BUILD_TYPE=Release -DLLAMA_DIR="$L" -DCMAKE_SYSTEM_NAME=watchOS -DCMAKE_OSX_SYSROOT="$1" -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=26.0 -DGGML_NATIVE=OFF -DGGML_CPU_ARM_ARCH="$2" -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY > "$B.log" 2>&1 || { tail -40 "$B.log"; exit 1; }
  cmake --build "$B" --target motor -j "$(sysctl -n hw.ncpu)" >> "$B.log" 2>&1 || { grep -E 'error|Error' -A6 "$B.log" | head -60; exit 1; }
  find "$B" -name '*.a' | xargs libtool -static -no_warning_for_no_symbols -o "$B/libMotorLLM.a"
  ls -la "$B/libMotorLLM.a"
}
mkdir -p build Vendor
arhiva watchos armv8.6-a+dotprod+fp16+i8mm
arhiva watchsimulator armv8.4-a+dotprod+fp16
rm -rf Vendor/MotorLLM.xcframework build/antet; mkdir -p build/antet/MotorLLM; cp Native/include/motor.h Native/include/module.modulemap build/antet/MotorLLM/
xcodebuild -create-xcframework -library build/motor-watchos/libMotorLLM.a -headers build/antet -library build/motor-watchsimulator/libMotorLLM.a -headers build/antet -output Vendor/MotorLLM.xcframework
