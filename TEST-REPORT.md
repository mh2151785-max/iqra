# IQRA test report

Build **1.3.0 (13)**, 25 December 2026, 23:02 EET.

This report is written to be read by someone who has never seen the project. It
says what was run, what passed, what did not, and why - and it names the things
this machine cannot prove at all, so that nothing here is mistaken for a claim
about a phone.

---

## The artefact this report belongs to

| | |
| --- | --- |
| APK | `iqra-1.3.0-release.apk`, 45,592,040 bytes |
| sha256 | `5aad75ba6e797450f04fb3be4c0c88875352287f57a2e845521b57ee9d269860` |
| versionName / versionCode | 1.3.0 / 13 |
| Signing certificate | CN=IQRA, OU=Mobile, O=IQRA, L=Cairo, ST=Cairo, C=EG, SHA-256 `05:C1:AF:98:26:41:FD:86:54:C7:F2:57:31:87:A2:23:49:D1:EF:F7:A1:34:3F:C3:79:5C:23:ED:AC:B8:49:85` - the release key, the same certificate as 1.2.0, so it installs over it |
| ABI | arm64-v8a only (`lib/arm64-v8a/libapp.so`, 7,734,232 bytes) |
| The Hafs font inside the APK | 242,368 bytes, sha256 `a0636e68e375af9552470d67773936f54d536e6586ce2608311b2fe7f9cbec3a` - byte-identical to the licensed file, unsubsetted |

## How to run the suite

    flutter pub get
    flutter test -j 1            # serially: see "One machine limit" below
    flutter analyze              # 0 errors

The suite is 100 test files and 381 tests. It renders real frames with the real
faces and the real databases; it is not a mock suite.

## The result

**370 of 381 pass in a parallel run; the remaining 11 are accounted for below,
and six of them pass when run the way they are built to run.**

The eleven, named:

| test | what it is |
| --- | --- |
| `hifz_clock_write_test` + `hifz_clock_read_test` | A two-process proof: the write half must run first with a fresh store (`IQRA_FRESH_STORE=1`), then the read half. Run that way both pass - two ranges survive the process boundary and the held one is due three days late. Run alone, in one process, the read half finds nothing to read. |
| `khatma_clock_write_test` + `khatma_clock_read_test` | The same shape: a 10-day plan started on 25 Dec is still there on 28 Dec and has caught up. Both pass as an ordered pair. |
| `persist_write_test` | The same shape again, and it also needs `XDG_DATA_HOME` set, which the ordered runner does. |
| `mushaf_ink_test` | **OPEN by design.** It rasterises a mushaf line to measure its ink height, and in this environment the font does not render, so every statistic is zero. It is guarded to fail on an empty measurement rather than pass on nothing, and it is not evidence of anything until it runs where the font renders. |
| `audit_frames_test` (4 of its 5 cases) | Only fails inside a **parallel** run. Cause found: every test process copies the bundled database to the same path, `.dart_tool/sqflite_common_ffi/databases/iqra-quran.db`, and with several processes at once one of them opens the file while another is still writing it - `SqliteException(26): file is not a database`. It is a shared-path collision between test processes, not a defect in the app. It passes 5/5 serially, and the whole suite is run serially in the check below. |

Nothing else is red. Every other file - the reader, the mushaf page fit, the
highlight, the adhan preview state, the licences page, the sources page, the
prayer times, the qibla, the adhkar, the khatma, the hifz, the backup, the
report path - passes.

## The frames

109 golden PNGs in `test/goldens/`. They are not decoration: several of the
findings this build fixes were found by opening them.

- `licences-hafs.png` and `licences-hafs-text.png` - the Hafs font row and the
  font's own EULA on screen.
- `page-552.png`, `page-589.png`, `page-604.png`, `band-page1.png` - the mushaf
  pages, including the three-surah page that used to run 12 dp past its frame.
- `highlight-ayah-*.png`, `follow-page2.png`, `follow-pill.png` - the recitation
  band, including the case where the band now covers the ayah's own medallion.

Regenerate them with `flutter test --update-goldens`, then **open them**. A
regenerated baseline only records what the tree renders today; it cannot catch a
regression nobody has looked for.

## One machine limit worth knowing

This box has 2 GB of RAM, and `flutter build apk` in one process is OOM-killed
every time - the Dart frontend server dies at about 890 MB (three attempts,
`dmesg` shows the kill each time). The build that produced this APK is the same
compile in two steps:

    flutter assemble -dTargetPlatform=android-arm64 -dBuildMode=release \
      -dTargetFile=lib/main.dart -dTrackWidgetCreation=false \
      -dTreeShakeIcons=true -dDartObfuscation=false \
      --output=build/app/intermediates/flutter/release \
      android_aot_bundle_release_android-arm64
    cd android && ./gradlew assembleRelease -x :app:compileFlutterBuildRelease

It needs `cmake;3.22.1` from the SDK for the `jni` package's native build. A
machine with 4 GB does it in one command.

## Two traps a future build must not fall into

1. **Signing is silent when the key is missing.** `android/app/build.gradle.kts`
   reads `/workspace/iqra-app/keys/key.properties` (or `$IQRA_KEYSTORE_PROPS`) and
   falls back to the **debug** key without a word if it is absent. The first
   packaging run of this build shipped a debug-signed APK for exactly that reason.
   Always check `apksigner verify --print-certs` against the release digest.
2. **`flutter test` in parallel collides on the shared database copy**, as above.
   Run it with `-j 1` unless that path collision is fixed in the harness.

## What this report cannot tell you

The adhan firing on a phone. The adhan preview's stream routing (media versus
alarm) - which stream a `MediaPlayer` asks for is chosen at runtime and no file
inspection can show it. The prayer alarm's behaviour under Doze. The reader's
feel in the hand. Those are device-only, and the only proof that counts for them
is a fired-log entry or his own eyes on his own phone.
