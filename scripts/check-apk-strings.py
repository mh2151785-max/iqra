#!/usr/bin/env python3
"""The publish gate: does this APK carry the code in the tree?

An APK built with `-x compileFlutterBuildRelease` packages whatever Dart
snapshot gradle last saw. That is how 1.3.16 (29) went out carrying code from
an hour earlier: the AOT bundle was rebuilt, the APK was not. So before an APK
is published, its own libapp.so is probed for strings that only exist in the
current tree, and for one that has always existed so a broken probe cannot
pass silently.

    python3 scripts/check-apk-strings.py build/app/outputs/apk/release/app-release.apk

Exits 1 and names the missing string when the build is stale.
"""
import sys
import zipfile

# Strings that must be in this release's code, and one that has been there from
# the start so a probe that finds nothing at all is a failure, not a pass.
MUST_HAVE = [
    "هل حفظت",          # the memorisation sheet (this release)
    "هذا الأسبوع",      # the weekly summary (this release)
    "مشاركة الآية",      # the share preview (this release)
    "بعد الفجر",         # the daily message's first window (this release)
    "الرسالة اليومية",   # the notification title (1.3.17)
    # 1.3.18: the walkthrough's panel pages carry a second line under the
    # subline, and the launch screen's wordmark has its own licence row. Both
    # are literal strings that only exist in this tree - neither is in 1.3.17's
    # libapp.so, which was checked before they were added here.
    "اختر المدة، ويقسم التطبيق الصفحات عليك",   # walkthrough page two
    "خط اسم التطبيق على شاشة الإطلاق",          # the Cormorant licence row
]
CANARY = "الفاتحة"


def utf16(haystack: bytes, needle: str) -> bool:
    return needle.encode("utf-16-le") in haystack


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check-apk-strings.py <apk>")
        return 2
    apk = sys.argv[1]
    with zipfile.ZipFile(apk) as z:
        names = [n for n in z.namelist() if n.endswith("libapp.so")]
        if not names:
            print(f"STALE: no libapp.so inside {apk}")
            return 1
        blob = b"".join(z.read(n) for n in names)
    if not utf16(blob, CANARY):
        print(f"PROBE BROKEN: the canary «{CANARY}» is not in libapp.so either")
        return 1
    missing = [s for s in MUST_HAVE if not utf16(blob, s)]
    if missing:
        print("STALE: " + ", ".join(f"«{s}»" for s in missing) + " missing from libapp.so")
        return 1
    print(f"OK: all {len(MUST_HAVE)} release strings and the canary are in libapp.so "
          f"({len(blob)} bytes across {len(names)} lib)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
