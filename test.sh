#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/cache
swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" -module-cache-path "$PWD/build/cache" -framework Carbon -D VERIFY Sources/*.swift Tests/*.swift -o build/Verify
build/Verify
if [[ "${1:-}" != "--core" ]]; then
  build/Verify --render
fi
