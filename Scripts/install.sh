#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="$HOME/Applications/MeGPT.app"
if pgrep -x MeGPT >/dev/null; then
  echo "请先在菜单栏完全退出正在运行的 MeGPT。" >&2
  exit 1
fi
codesign --verify build/MeGPT.app
codesign -d -r- build/MeGPT.app 2>&1 | grep -q 'local.megpt.pixel' || { echo "请先完成本机固定签名。" >&2; exit 1; }
mkdir -p "$HOME/Applications"
if [[ -e "$dest" ]]; then
  [[ "$(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist")" == local.megpt.pixel ]] || exit 1
fi
ditto --norsrc --noextattr build/MeGPT.app "$dest"
codesign --verify --strict "$dest"
echo "安装完成 $dest"
