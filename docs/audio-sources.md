# Recordings shipped inside the APK

These files are bundled, not streamed, so they are outside the coverage of the
Tanzil / recitation sources in the app's own Sources page. Each one is listed
with its size and checksum so a build can be audited byte for byte.

| Recording | File | Bytes | sha256 | Source |
| --- | --- | --- | --- | --- |
| The fifth adhan | `android/app/src/main/res/raw/adhan_5.mp3` | 2,956,688 | `cd2632fd8b26c5a493d866ed54e9ddeb0782c99a50fc4bf1bb59876353b7efce` | **needs the owner's answer** |
| Salawat on the Prophet | `android/app/src/main/res/raw/salawat.mp3` | 544,561 | `a4691538725c37d35345ecc912b80961687532989180c8e5dda7f28333f05199` | **needs the owner's answer** |

Both arrived from the owner as Telegram audio files on 29 December and are
byte-identical to what he sent. The source line stays empty until he names
where they came from; a guessed attribution is worse than a stated gap. When
his answer arrives, it goes here and into the Sources page in
`lib/ui/more_page.dart` (`SectionHeader('تسجيلات صوتية')`).
