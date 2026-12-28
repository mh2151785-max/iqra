#!/usr/bin/env python3
"""The third half of the publish gate: is this APK whole, next to a release that was?

`check-apk-strings.py` proves the Dart snapshot is this tree's code.
`check-apk-assets.py` proves the APK matches the bundle gradle was told to
package. Neither could catch what 1.3.18 shipped: the bundle itself was empty, so
the APK agreed with it file for file - 39 entries, and three of them zero bytes,
with no MaterialIcons font anywhere. The app opened with every Material icon
blank.

So this one compares against a release that is known to be good, downloaded from
GitHub rather than read out of build/ - the two mistakes that produced 1.3.18
both lived in build/. It fails when:

  * any asset in the reference is absent from the new APK,
  * any bundled file in the new APK is zero bytes,
  * `fonts/MaterialIcons-Regular.otf` is missing or empty,
  * `FontManifest.json` is missing, empty, or does not name MaterialIcons.

Extra assets are printed and allowed: adding a file is a change, not a stale
package.

    python3 scripts/check-apk-against-release.py <new.apk> <reference.apk>
"""
import sys
import zipfile

PREFIX = "assets/flutter_assets/"
ICONS = PREFIX + "fonts/MaterialIcons-Regular.otf"
MANIFEST = PREFIX + "FontManifest.json"


def entries(apk):
    with zipfile.ZipFile(apk) as z:
        return {
            i.filename: i.file_size
            for i in z.infolist()
            if i.filename.startswith(PREFIX)
        }


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: check-apk-against-release.py <new.apk> <reference.apk>")
        return 2
    new_apk, ref_apk = sys.argv[1], sys.argv[2]
    new = entries(new_apk)
    ref = entries(ref_apk)
    if not ref:
        print(f"PROBE BROKEN: the reference {ref_apk} has no assets")
        return 1
    if not new:
        print(f"PROBE BROKEN: {new_apk} has no assets")
        return 1

    bad = []

    missing = sorted(set(ref) - set(new))
    for name in missing[:20]:
        bad.append(f"MISSING: {name} is in the reference and not in this APK")
    if missing:
        bad.append(f"MISSING: {len(missing)} of the reference's {len(ref)} "
                   f"assets are not in this APK")

    empty = sorted(n for n, size in new.items() if size == 0)
    for name in empty[:20]:
        bad.append(f"EMPTY: {name} is 0 bytes")
    if empty:
        bad.append(f"EMPTY: {len(empty)} bundled files are 0 bytes")

    if ICONS not in new or new[ICONS] == 0:
        bad.append(f"ICONS: {ICONS} is "
                   f"{'missing' if ICONS not in new else '0 bytes'}")
    if MANIFEST not in new or new[MANIFEST] == 0:
        bad.append(f"MANIFEST: {MANIFEST} is "
                   f"{'missing' if MANIFEST not in new else '0 bytes'}")
    else:
        with zipfile.ZipFile(new_apk) as z:
            text = z.read(MANIFEST).decode("utf-8", "replace")
        if "MaterialIcons" not in text:
            bad.append("MANIFEST: FontManifest.json does not name MaterialIcons")

    if bad:
        for line in bad:
            print(line)
        return 1

    extra = sorted(set(new) - set(ref))
    print(f"OK: all {len(ref)} assets of the reference are here, none of "
          f"{len(new)} is empty, MaterialIcons is {new[ICONS]} B and the "
          f"manifest is {new[MANIFEST]} B")
    if extra:
        print(f"ADDED: {len(extra)} asset(s) the reference does not have: "
              f"{', '.join(extra[:10])}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
