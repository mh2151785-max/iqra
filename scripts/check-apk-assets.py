#!/usr/bin/env python3
"""The second half of the publish gate: are this build's assets in the APK?

`check-apk-strings.py` proves the Dart snapshot is this tree's code. It cannot
see the assets, and the two can disagree: the first 1.3.18 package carried the
new libapp.so and the previous release's assets - no Cormorant font, no
keyed-out mark - because the flutter task that copies the asset bundle was
skipped along with the one that copies the snapshot.

So this compares the bundle gradle was told to package
(build/app/intermediates/flutter/release/flutter_assets) with what is actually
inside the APK, file by file: same names, same sizes. A missing file, an extra
file or a size that disagrees is a stale package, and it exits 1.

    python3 scripts/check-apk-assets.py build/app/outputs/apk/release/app-release.apk
"""
import os
import sys
import zipfile

BUNDLE = "build/app/intermediates/flutter/release/flutter_assets"
PREFIX = "assets/flutter_assets/"


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check-apk-assets.py <apk>")
        return 2
    apk = sys.argv[1]
    if not os.path.isdir(BUNDLE):
        print(f"PROBE BROKEN: no asset bundle at {BUNDLE}")
        return 1

    on_disk = {}
    for root, _dirs, files in os.walk(BUNDLE):
        for name in files:
            path = os.path.join(root, name)
            rel = os.path.relpath(path, BUNDLE).replace(os.sep, "/")
            on_disk[PREFIX + rel] = os.path.getsize(path)

    with zipfile.ZipFile(apk) as z:
        in_apk = {
            i.filename: i.file_size
            for i in z.infolist()
            if i.filename.startswith(PREFIX)
        }

    missing = sorted(set(on_disk) - set(in_apk))
    extra = sorted(set(in_apk) - set(on_disk))
    differ = sorted(
        n for n in set(on_disk) & set(in_apk) if on_disk[n] != in_apk[n]
    )
    if missing or extra or differ:
        for n in missing[:10]:
            print(f"STALE: {n} is in the bundle and not in the APK")
        for n in extra[:10]:
            print(f"STALE: {n} is in the APK and not in the bundle")
        for n in differ[:10]:
            print(f"STALE: {n} is {on_disk[n]} B in the bundle and "
                  f"{in_apk[n]} B in the APK")
        print(f"STALE: {len(missing)} missing, {len(extra)} extra, "
              f"{len(differ)} size mismatches")
        return 1

    print(f"OK: all {len(on_disk)} bundled assets are in the APK at their "
          f"bundle sizes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
