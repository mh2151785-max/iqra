#!/usr/bin/env bash
# Publish a built APK as a GitHub release.
#
# The token is never in this tree and never left in /tmp. It comes from the
# vault, which is the only place a secret is allowed to rest:
#
#   1. in the agent sandbox, ask the vault for the value as a file. The item is
#      a login named exactly:
#        GitHub API token (mh2151785-max)
#      username `mh2151785-max`, the token in its password field, created by
#      the vault request of 28 December 2026. On 28 December the docs named
#      this item and `tools vault list` did not have it, which cost a release
#      cycle; `tools vault list` is the check, and the name above is the one
#      the request now creates.
#        tools vault write-file --key password \
#          --name 'GitHub API token (mh2151785-max)' --return-channel telegram
#      it returns a path such as /home/sandbox/.vault/<item>-<id>/password,
#      mode 0600, and never the value itself;
#   2. copy that file into this box, which is where the APK and curl live:
#        tools workspace put --path <that path>
#   3. run this script with the copied path;
#   4. delete the copy in both boxes.
#
# The vault refuses the copy until the owner has allowed sandbox use for the
# item; it answers with an approval link for him, which goes to the parent
# verbatim and is retried once he has allowed it.
#
# Usage:
#   scripts/publish-release.sh <apk> <tag> <release-name> <body.md> <token-file>
#
# What it does, in order: create the release, upload the APK under the asset
# name the permanent link uses (iqra.apk), then read the bytes back from
# /releases/latest/download/iqra.apk and compare the hash with the file it
# uploaded. It prints the release URL and the two hashes. It does not touch
# the token: it is read into a variable and never echoed.
set -euo pipefail
cd "$(dirname "$0")/.."

APK=${1:?usage: publish-release.sh <apk> <tag> <name> <body.md> <token-file>}
TAG=${2:?missing tag}
NAME=${3:?missing release name}
BODY=${4:?missing body file}
TOKEN_FILE=${5:?missing token file}

OWNER=mh2151785-max
REPO=iqra
ASSET=iqra.apk

for f in "$APK" "$BODY" "$TOKEN_FILE"; do
  [ -f "$f" ] || { echo "missing $f"; exit 1; }
done
mode=$(stat -c '%a' "$TOKEN_FILE")
[ "$mode" = "600" ] || echo "warning: $TOKEN_FILE is mode $mode, not 600"

TOKEN=$(cat "$TOKEN_FILE")
[ -n "$TOKEN" ] || { echo "the token file is empty"; exit 1; }
auth=(-H "Authorization: token $TOKEN" -H "Accept: application/vnd.github+json")

echo "== 1/3 create the release $TAG"
python3 - "$TAG" "$NAME" "$BODY" > /tmp/release-payload.json <<'PY'
import json, sys
tag, name, body = sys.argv[1], sys.argv[2], open(sys.argv[3], encoding='utf-8').read()
print(json.dumps({'tag_name': tag, 'name': name, 'body': body,
                  'draft': False, 'prerelease': False}, ensure_ascii=False))
PY
CREATE=$(curl -sS -w '\n%{http_code}' -X POST "${auth[@]}" \
  --data-binary @/tmp/release-payload.json \
  "https://api.github.com/repos/$OWNER/$REPO/releases")
code=$(printf '%s' "$CREATE" | tail -1)
payload=$(printf '%s' "$CREATE" | sed '$d')
if [ "$code" != "201" ]; then
  echo "create failed: HTTP $code"; printf '%s\n' "$payload" | head -5; exit 1
fi
ID=$(printf '%s' "$payload" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')
URL=$(printf '%s' "$payload" | python3 -c 'import json,sys; print(json.load(sys.stdin)["html_url"])')
echo "release $ID $TAG $URL"

echo "== 2/3 upload $APK as $ASSET"
UP=$(curl -sS -w '\n%{http_code}' -X POST "${auth[@]}" \
  -H "Content-Type: application/vnd.android.package-archive" \
  --data-binary "@$APK" \
  "https://uploads.github.com/repos/$OWNER/$REPO/releases/$ID/assets?name=$ASSET")
code=$(printf '%s' "$UP" | tail -1)
if [ "$code" != "201" ]; then
  echo "upload failed: HTTP $code"; printf '%s\n' "$UP" | head -3; exit 1
fi

echo "== 3/3 read it back from the permanent link"
curl -sSL --max-time 300 -o /tmp/published.apk \
  "https://github.com/$OWNER/$REPO/releases/latest/download/$ASSET"
built=$(md5sum "$APK" | cut -d' ' -f1)
served=$(md5sum /tmp/published.apk | cut -d' ' -f1)
echo "built:   $built ($(stat -c%s "$APK") bytes)"
echo "served:  $served ($(stat -c%s /tmp/published.apk) bytes)"
[ "$built" = "$served" ] || { echo "THE SERVED FILE IS NOT THE BUILT FILE"; exit 1; }
# Same bytes is not the same as a whole app: the served file is put through the
# reference gate too, because that is the copy a person downloads.
REF=${IQRA_REFERENCE_APK:-/tmp/iqra-reference-1.3.17.apk}
REF_URL=https://github.com/$OWNER/$REPO/releases/download/v1.3.17/iqra.apk
REF_MD5=4784d5ba95a6ab73bbaf66e59aca8ca2
if [ ! -f "$REF" ]; then
  curl -sSL --max-time 300 -o "$REF" "$REF_URL"
fi
echo "$REF_MD5  $REF" | md5sum -c - >/dev/null || {
  echo "THE REFERENCE IS NOT THE 1.3.17 RELEASE: $REF"; exit 1; }
python3 scripts/check-apk-against-release.py /tmp/published.apk "$REF"
echo "published: $URL"
echo "permanent: https://github.com/$OWNER/$REPO/releases/latest/download/$ASSET"
