#!/usr/bin/env bash
# One release build, in the order that actually works, with the gates at the end.
#
# This box has 2 GB and `flutter build apk` in one process is OOM-killed, so the
# compile and the packaging are separate steps. That split is what makes the
# traps: gradle's `-x compileFlutterBuildRelease` packages three things from the
# intermediates directory, and only one of them is refreshed by hand.
#
#   1. the snapshot, build/app/intermediates/flutter/release/<abi>/app.so - only
#      written by the task we skip, so it is copied in below. 1.3.16 (29)
#      shipped a stale snapshot that way.
#   2. the asset bundle, .../flutter_assets - also only written by that task, so
#      it is regenerated below. The first 1.3.18 package shipped the new code
#      with the previous release's assets: no Cormorant font, no keyed-out mark.
#   3. the version, android/local.properties - written by the `flutter` tool,
#      which this script never runs. Left alone the APK declares the previous
#      release's number, which is what that same package did: 1.3.17 (30) with
#      1.3.18's code inside.
#
# All three are now steps here, and all three are checked on the built APK
# before anyone is told it is ready: strings for the code, the bundle for the
# assets, and aapt2 for the version.
#
# A fourth gate closes what the first three could not see. 1.3.18 passed all of
# them: the bundle itself had emptied (AssetManifest, FontManifest and NOTICES.Z
# all 0 bytes, no MaterialIcons, no CupertinoIcons), so the APK matched the
# bundle perfectly and the strings were all there - and every icon in the app
# drew blank. The comparison is therefore against a release known to be good,
# downloaded from GitHub and pinned by hash, never against anything in build/.
set -euo pipefail
cd "$(dirname "$0")/.."
. /tmp/tc/env.sh

ABI=arm64-v8a
APK=build/app/outputs/apk/release/app-release.apk

# The version the APK declares comes from android/local.properties, and that
# file is written by the `flutter` tool - which this script never runs. Left
# alone it keeps the previous release's numbers: the first packaging run of
# 1.3.18 shipped versionCode 30 / versionName 1.3.17 with all the new code
# inside. It is rewritten from pubspec here, and the built APK is checked
# against pubspec at the end, so a stale number cannot leave this script.
VERSION_LINE=$(sed -n 's/^version: *//p' pubspec.yaml)
VERSION_NAME=${VERSION_LINE%%+*}
VERSION_CODE=${VERSION_LINE##*+}
if [ -z "$VERSION_NAME" ] || [ -z "$VERSION_CODE" ]; then
  echo "cannot read version from pubspec.yaml"; exit 1
fi
echo "== 0/5 version $VERSION_NAME ($VERSION_CODE) from pubspec"
sed -i "s/^flutter.versionName=.*/flutter.versionName=$VERSION_NAME/; \
        s/^flutter.versionCode=.*/flutter.versionCode=$VERSION_CODE/" android/local.properties
grep -q "^flutter.versionCode=$VERSION_CODE$" android/local.properties || {
  echo "local.properties did not take the version"; exit 1; }

echo "== 1/5 dart compile"
flutter assemble --no-version-check \
  -dTargetPlatform=android-arm64 -dTargetFile=lib/main.dart -dBuildMode=release \
  --output=build/android_$ABI android_aot_bundle_release_android-arm64

echo "== 2/5 the asset bundle, and the snapshot where gradle looks"
# The asset bundle is the other half of the same trap: skipping the flutter task
# leaves build/app/intermediates/flutter/release/flutter_assets as it was, so a
# build carries the previous release's assets - the first 1.3.18 package had the
# new code and no Cormorant font and no keyed-out mark. This task regenerates
# it; it also clears the intermediates directory, which is why the copy below
# comes after it and not before.
(cd android && ./gradlew :app:compileFlutterBuildRelease --offline)
mkdir -p build/app/intermediates/flutter/release/$ABI
cp -f build/android_$ABI/$ABI/app.so build/app/intermediates/flutter/release/$ABI/app.so

# 29 Dec: step 2's `:app:compileFlutterBuildRelease` re-runs the kernel
# snapshot inside gradle and is OOM-killed on this box (dart:frontend_s at
# ~890 MB). Step 1 already writes both the snapshot and flutter_assets, so the
# two are copied in by hand and the task is skipped entirely.
echo "== 2b/5 the bundle and the snapshot, copied in by hand"
rm -rf build/app/intermediates/flutter/release/flutter_assets
cp -r build/android_$ABI/flutter_assets build/app/intermediates/flutter/release/flutter_assets
mkdir -p build/app/intermediates/flutter/release/$ABI
cp -f build/android_$ABI/$ABI/app.so build/app/intermediates/flutter/release/$ABI/app.so

# Packaging is the other end of the memory problem: ApkFlinger reads the whole
# APK into the heap and dies at 192 MB (and at 900 MB, because gradle.properties
# caps it). -Xmx1200m on the daemon is what lets it finish; the dart frontend is
# not running at this point, so the memory is free.
sed -i 's/^org.gradle.jvmargs=.*/org.gradle.jvmargs=-Xmx1200m -XX:MaxMetaspaceSize=320m -XX:+UseSerialGC/' android/gradle.properties
trap 'git checkout -- android/gradle.properties 2>/dev/null || true' EXIT

echo "== 3/5 gradle"
(cd android && ./gradlew :app:assembleRelease --offline --configuration-cache --build-cache \
  -x :app:compileFlutterBuildRelease -x lintVitalAnalyzeRelease -x lintVitalRelease)

echo "== 4/5 gates"
python3 scripts/check-apk-strings.py "$APK"
python3 scripts/check-apk-assets.py "$APK"

# The reference: the 1.3.17 release, fetched once and pinned. Its hash is in the
# script because a reference that can drift is not a reference.
REF=${IQRA_REFERENCE_APK:-/tmp/iqra-reference-1.3.17.apk}
REF_URL=https://github.com/mh2151785-max/iqra/releases/download/v1.3.17/iqra.apk
REF_MD5=4784d5ba95a6ab73bbaf66e59aca8ca2
if [ ! -f "$REF" ]; then
  echo "-- fetching the 1.3.17 reference to $REF"
  curl -sSL --max-time 300 -o "$REF" "$REF_URL"
fi
echo "$REF_MD5  $REF" | md5sum -c - >/dev/null || {
  echo "THE REFERENCE IS NOT THE 1.3.17 RELEASE: $REF"; exit 1; }
python3 scripts/check-apk-against-release.py "$APK" "$REF"

echo "== 5/5 the version the APK declares"
. /tmp/tc/env.sh
BADGING=$(/tmp/tc/android-sdk/build-tools/36.0.0/aapt2 dump badging "$APK")
echo "$BADGING" | head -1
echo "$BADGING" | grep -q "versionCode='$VERSION_CODE'" || {
  echo "STALE VERSION: the APK is not $VERSION_CODE"; exit 1; }
echo "$BADGING" | grep -q "versionName='$VERSION_NAME'" || {
  echo "STALE VERSION: the APK is not $VERSION_NAME"; exit 1; }
echo "ready: $APK"
