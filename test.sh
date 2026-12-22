#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
swiftc -module-cache-path "${MODULE_CACHE:-$PWD/build/cache}" -target "$(uname -m)-apple-macosx14.0" Engine.swift Test.swift -o build/SecondPayTests
TZ=Asia/Shanghai ./build/SecondPayTests
TZ=America/Los_Angeles ./build/SecondPayTests
