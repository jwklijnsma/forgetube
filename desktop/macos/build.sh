#!/bin/bash
# Builds Forgetube.app for macOS (universal: Apple Silicon + Intel).
set -euo pipefail
cd "$(dirname "$0")"

rm -rf build
mkdir -p build

echo "Compiling (arm64)…"
swiftc -O -target arm64-apple-macos13.0 main.swift Updater.swift -o build/Forgetube-arm64

echo "Compiling (x86_64)…"
swiftc -O -target x86_64-apple-macos13.0 main.swift Updater.swift -o build/Forgetube-x86_64

echo "Bundling…"
lipo -create build/Forgetube-arm64 build/Forgetube-x86_64 -output build/Forgetube
rm -rf build/Forgetube.app
mkdir -p build/Forgetube.app/Contents/MacOS build/Forgetube.app/Contents/Resources
cp build/Forgetube build/Forgetube.app/Contents/MacOS/
cp Info.plist build/Forgetube.app/Contents/
cp ../../web/subscriptions.js build/Forgetube.app/Contents/Resources/

codesign --force --sign - build/Forgetube.app

echo ""
echo "Built: $(pwd)/build/Forgetube.app"