"""Assemble the Linux test IPA using the same converter, entitlements and IPA checks."""
import os
from pathlib import Path
import plistlib
import shutil

from ci.packaging.native.packaging_workspace import ASSETS, regular_asset
from package_livecontainer_combined import package


def main():
    work = Path("combined-work").resolve()
    work.mkdir()
    for name in ASSETS:
        target = work / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(regular_asset(Path("sources/LiveContainer"), name), target)

    apps = []
    for owner in ("LiveContainer", "SideStore"):
        app = Path(f"products/{owner}/Build/Products/Release-iphoneos/{owner}.app").resolve(strict=True)
        for info in [app / "Info.plist", *app.glob("PlugIns/*.appex/Info.plist")]:
            if info.is_symlink():
                raise ValueError("Linked application metadata")
            data = plistlib.loads(info.read_bytes())
            data["LCBuilderCommit"] = os.environ["GITHUB_SHA"]
            info.write_bytes(plistlib.dumps(data, fmt=plistlib.FMT_BINARY, sort_keys=False))
        apps.append(app)
    package(work, *apps, Path("dist/LiveContainer-SideStore.ipa"), guest_runner=os.environ["GUEST_RUNNER"])


if __name__ == "__main__":
    main()
