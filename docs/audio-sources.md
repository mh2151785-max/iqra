# Recordings shipped inside the APK

These files are bundled, not streamed, so they are outside the coverage of the
Tanzil / recitation sources in the app's own Sources page. Each one is listed
with its size and checksum so a build can be audited byte for byte.

| Recording | File | Bytes | sha256 | Source |
| --- | --- | --- | --- | --- |
| The fifth adhan | `android/app/src/main/res/raw/adhan_5.mp3` | 2,956,688 | `cd2632fd8b26c5a493d866ed54e9ddeb0782c99a50fc4bf1bb59876353b7efce` | The user (Mohamed), by Telegram, 29 December 2026. Origin: TikTok, with no source or licence stated. Decision: the user chose to keep both files as they are. |
| Salawat on the Prophet | `android/app/src/main/res/raw/salawat.mp3` | 544,561 | `a4691538725c37d35345ecc912b80961687532989180c8e5dda7f28333f05199` | The user (Mohamed), by Telegram, 29 December 2026. Origin: TikTok, with no source or licence stated. Decision: the user chose to keep both files as they are. |

Both arrived from the owner as Telegram audio files on 29 December and are
byte-identical to what he sent. On 29 December he answered where they came
from and decided they ship as they are: the source and the decision are in the
table above, and in the Sources page in `lib/ui/more_page.dart`
(`SectionHeader('تسجيلات صوتية')`). This is a record, not a clearance: the
files carry no stated licence, and that is the owner's call to make.
