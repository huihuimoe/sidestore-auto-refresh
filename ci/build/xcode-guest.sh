#!/bin/bash
set -euo pipefail
export SWIFTBUILD_LAUNCH_IN_PROCESS=1
export XCBUILD_LAUNCH_IN_PROCESS=1
cd /work/workspace
xcodebuild -version | grep -Fx 'Xcode 26.4.1'
mux=sources/SideStore/Dependencies/minimuxer
ssl=GeneratedDependencies/OpenSSL35
mkdir -p "$mux/DeviceGateway/LocalBinary" "sources/LiveContainer/$ssl" "$mux/GeneratedDependencies/RemotePairingKit/$ssl"
rm -rf "$PWD/$mux/DeviceGateway/LocalBinary/IDevice.xcframework" \
  "$PWD/sources/LiveContainer/$ssl/OpenSSL.xcframework" \
  "$PWD/$mux/GeneratedDependencies/RemotePairingKit/$ssl/OpenSSL.xcframework"
xcodebuild -create-xcframework -library "$PWD/ios-libraries/libidevice_ffi.a" \
  -headers "$PWD/sources/idevice/swift/include" -output "$PWD/$mux/DeviceGateway/LocalBinary/IDevice.xcframework"
xcodebuild -create-xcframework -framework "$PWD/ios-libraries/OpenSSL.framework" \
  -output "$PWD/sources/LiveContainer/$ssl/OpenSSL.xcframework"
cp -R "sources/LiveContainer/$ssl/OpenSSL.xcframework" "$mux/GeneratedDependencies/RemotePairingKit/$ssl/"

for owner in LiveContainer SideStore; do
  project=$owner
  if [[ $owner == SideStore ]]; then project=AltStore; fi
  xcodebuild -project "sources/$owner/$project.xcodeproj" -scheme "$owner" \
    -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
    -derivedDataPath "$PWD/products/$owner" -clonedSourcePackagesDirPath /work/SourcePackages \
    -onlyUsePackageVersionsFromResolvedFile -disableAutomaticPackageResolution -skipPackageUpdates \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CLANG_COVERAGE_MAPPING=NO build
done
