#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$root/build/cache"
swiftc -swift-version 5 -module-cache-path "$root/build/cache" \
  "$root/Sources/Domain.swift" "$root/Sources/PixelArt.swift" "$root/Sources/PetPack.swift" \
  "$root/Scripts/PetTool.swift" -o "$root/build/pet-tool"
exec "$root/build/pet-tool" "$@"
