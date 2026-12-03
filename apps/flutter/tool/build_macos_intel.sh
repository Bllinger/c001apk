#!/bin/bash
set -euo pipefail

cd "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

flutter_bin=${FLUTTER_BIN:-flutter}
version=${1:-0.1.0}
build_number=${2:-1}
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode_26.5.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode_26.5.app/Contents/Developer
fi
if [[ $(uname -m) != x86_64 ]]; then
  echo 'Run this build on the Intel Mac that will verify the app.' >&2
  exit 1
fi
xcodebuild -version
"$flutter_bin" --version
"$flutter_bin" pub get --enforce-lockfile
"$flutter_bin" build macos --release --no-pub --build-name "$version" --build-number "$build_number"

app="$PWD/build/macos/Build/Products/Release/c001apk.app"
[[ -x "$app/Contents/MacOS/c001apk" ]]
while IFS= read -r -d '' candidate; do
  if /usr/bin/file -b "$candidate" | /usr/bin/grep -q 'Mach-O'; then
    /usr/bin/lipo -verify_arch x86_64 "$candidate"
  fi
done < <(/usr/bin/find "$app/Contents" -type f -print0)
/usr/bin/codesign --verify --deep --strict "$app"
printf '\nIntel macOS app: %s\n' "$app"
