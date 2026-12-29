"""Device-only inputs for the fork's Linux test IPA. No native qualification receipt."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

import build
from build_ios import decorate
from embedded import patch_manifest, source_entries

LIBS = Path("ios-libraries").resolve()


def compile_device():
    pins = json.loads(Path(__file__).with_name("source.json").read_text())
    archive = Path("openssl.tar.gz")
    subprocess.run(["curl", "-fsSL", "--retry", "3", pins["source_url"], "-o", archive], check=True)
    source = build.unpack(archive, Path("openssl-src"), pins["sha256"])
    prefix = Path("openssl-install").resolve()
    cc = os.environ["CC_aarch64_apple_ios"]
    env = dict(os.environ, CC=cc, AR=os.environ["AR_aarch64_apple_ios"],
               RANLIB="llvm-ranlib", SDKROOT=os.environ["IPHONEOS_SDKROOT"], CFLAGS="-Os -fPIC")
    subprocess.run(["perl", "Configure", "darwin64-arm64-cc", "no-shared", "no-module",
                    "enable-legacy", "no-asm", "--libdir=lib", f"--prefix={prefix}"],
                   cwd=source, env=env, check=True)
    for target in ("build_libs", "install_dev"):
        subprocess.run(["make", "-j3", target], cwd=source, env=env, check=True)
    framework = LIBS / "OpenSSL.framework"
    shutil.copytree(prefix / "include/openssl", framework / "Headers")
    decorate(framework, "iphoneos")
    # Global -all_load also pulls duplicate compiler-rt objects from the cross toolchain.
    subprocess.run([cc, "-dynamiclib", "-Wl,-force_load", prefix / "lib/libssl.a",
                    "-Wl,-force_load", prefix / "lib/libcrypto.a",
                    "-Wl,-install_name,@rpath/OpenSSL.framework/OpenSSL",
                    "-Wl,-current_version," + pins["version"], "-Wl,-compatibility_version,3.0.0",
                    "-o", framework / "OpenSSL"], check=True)


def stage():
    shutil.copy2(LIBS / "idevice.h", "sources/idevice/swift/include/idevice.h")
    upstream = Path("sources/RemotePairingKit")
    _, entries = source_entries(upstream)
    overlay = Path("sources/SideStore/Dependencies/minimuxer/GeneratedDependencies/RemotePairingKit")
    overlay.mkdir(parents=True)
    for name in entries:
        target = overlay / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(upstream / name, target)
    manifest = overlay / "Package.swift"
    manifest.write_bytes(patch_manifest(manifest.read_bytes()))


if __name__ == "__main__":
    {"build": compile_device, "stage": stage}[sys.argv[1]]()
