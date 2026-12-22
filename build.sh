#!/bin/bash
set -eu
cd "$(dirname "$0")"
build="${1:-$PWD/build}"
mkdir -p "$build/Pay.iconset"
build=$(cd "$build" && pwd)
target="$build/秒薪.app/Contents"
mkdir -p "$target/MacOS" "$target/Resources"
cp Info.plist "$target/"
flags=(-module-cache-path "${MODULE_CACHE:-$build/cache}" App.swift Card.swift Engine.swift Settings.swift)
swiftc "${flags[@]}" -target "$(uname -m)-apple-macosx14.0" -D PREVIEW Preview.swift -o "$build/render"
(cd "$build" && ./render)
python3 - "$build" <<'PY'
import sys,struct,pathlib
folder=pathlib.Path(sys.argv[1])
def chunk(name,data):
    return name.encode()+struct.pack('>I',len(data)+8)+data
result=b''
for kind,size in zip(['icp4','ic11','icp5','ic12','ic07','ic13','ic08','ic14','ic09','ic10'],[16,16,32,32,128,128,256,256,512,512]):
    retina='@2x' if kind in ('ic11','ic12','ic13','ic14','ic10') else ''
    result+=chunk(kind,(folder/'Pay.iconset'/f'icon_{size}x{size}{retina}.png').read_bytes())
(folder/'Pay.icns').write_bytes(chunk('icns',result))
PY
cp "$build/Pay.icns" "$target/Resources/"
for cpu in x86_64 arm64; do
    swiftc "${flags[@]}" -target "$cpu-apple-macosx14.0" -O -o "$build/pay-$cpu"
done
lipo -create "$build/pay-x86_64" "$build/pay-arm64" -output "$target/MacOS/SecondPay"
codesign --force --sign - "$build/秒薪.app"
codesign --verify --strict "$build/秒薪.app"
