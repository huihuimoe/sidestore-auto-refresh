#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ ${XCODE_ARCHIVE_URL:-} != https://* || ! ${XCODE_ARCHIVE_SHA256:-} =~ ^[[:xdigit:]]{64}$ ]]; then
  echo "::error::Set XCODE_ARCHIVE_URL (HTTPS) and XCODE_ARCHIVE_SHA256 (64 hex digits)." >&2
  exit 1
fi

dir="$RUNNER_TEMP/private-xcode"
mkdir "$dir"
xip="$dir/Xcode.xip"
trap 'rm -f "$xip"' ERR
# Do not forward private headers to redirect targets or log signed URLs.
status=$(curl -q --silent --globoff --retry 3 --header @- --output "$xip" \
  --write-out '%{http_code}' "$XCODE_ARCHIVE_URL" <<< "${XCODE_ARCHIVE_HEADERS:-}") || {
  echo "::error::Xcode download failed (curl exit $?)." >&2
  exit 1
}
if [[ $status != 200 ]]; then
  echo "::error::Xcode download returned HTTP $status. Use a direct HTTPS URL." >&2
  exit 1
fi
printf '%s  %s\n' "$XCODE_ARCHIVE_SHA256" "$xip" | sha256sum --check -
unset XCODE_ARCHIVE_URL XCODE_ARCHIVE_SHA256 XCODE_ARCHIVE_HEADERS
