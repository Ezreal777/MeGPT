#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p build/cache build/MeGPT.iconset
args=(-target "$(uname -m)-apple-macosx14.0" -module-cache-path "$PWD/build/cache" -swift-version 5)
app="$PWD/build/MeGPT.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
swiftc "${args[@]}" Sources/Domain.swift Sources/PixelArt.swift Sources/PetPack.swift Sources/Avatar.swift Sources/Characters.swift Scripts/Icon.swift -o build/make-icon
build/make-icon build/MeGPT.iconset "$app/Contents/Resources/MeGPT.icns"
swiftc "${args[@]}" -O -whole-module-optimization -framework Carbon Sources/*.swift -o build/MeGPT
cp build/MeGPT "$app/Contents/MacOS/MeGPT"
if [[ "${1:-}" == "--compile-only" ]]; then
  echo '原生编译完成，尚未使用钥匙串签名。'
  exit 0
fi
Scripts/sign.sh
if [[ "${1:-}" == "--install" ]]; then
  Scripts/install.sh
fi
