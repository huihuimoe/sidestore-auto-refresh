#!/usr/bin/env bash
set -euo pipefail

export IPHONEOS_DEPLOYMENT_TARGET=15.0
export RUSTUP_TOOLCHAIN=1.98.1
rustup toolchain install "$RUSTUP_TOOLCHAIN" --profile minimal --target aarch64-apple-ios
cargo install --locked bindgen-cli --version 0.72.1 --root "$RUNNER_TEMP/bindgen"
export PATH="$RUNNER_TEMP/bindgen/bin:$PATH"
(
  cd sources/idevice
  SDKROOT="$IPHONEOS_SDKROOT" cargo build --locked --release --target aarch64-apple-ios \
    --features obfuscate --manifest-path ffi/Cargo.toml
)
mkdir ios-libraries
cp sources/idevice/target/aarch64-apple-ios/release/libidevice_ffi.a sources/idevice/ffi/idevice.h ios-libraries/
python3 ci/build/openssl/cross_ios.py build
tar -cf ios-libraries.tar ios-libraries
