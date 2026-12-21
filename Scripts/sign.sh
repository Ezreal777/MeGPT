#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
name='MeGPT Local Development'
keychain="$HOME/Library/Keychains/login.keychain-db"
identity="$(security find-identity -p codesigning "$keychain" | awk -v name="\"$name\"" 'index($0,name){print $2;exit}')"
if [[ -z "$identity" ]]; then
  echo "未找到登录钥匙串签名身份，请先执行 ./Scripts/setup-signing.sh" >&2
  exit 1
fi
# File Provider may add FinderInfo to packages inside Documents. Stage only the build outputs.
stage="$(mktemp -d -t MeGPT-build)"
app="$stage/MeGPT.app"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$app"
ditto --norsrc --noextattr build/MeGPT.app/Contents "$app/Contents"
codesign --force --timestamp=none --sign "$identity" --keychain "$keychain" "$app"
codesign --verify --strict --verbose=2 "$app"
codesign -d -r- "$app"
ditto --norsrc --noextattr "$app/Contents" build/MeGPT.app/Contents
if xattr -p com.apple.FinderInfo build/MeGPT.app >/dev/null 2>&1; then
    xattr -d com.apple.FinderInfo build/MeGPT.app || true
fi
codesign --verify build/MeGPT.app
