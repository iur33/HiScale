#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=26.0
app="${1:-.}/HiScale.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" .build
cp Info.plist "$app/Contents/"
bash make-icon.sh
cp .build/icons/Silver.icns .build/icons/Assets.car "$app/Contents/Resources/"
clang -target arm64-apple-macosx26.0 -fobjc-arc -c Bridge.m -o .build/bridge.o
swiftc -target arm64-apple-macosx26.0 -parse-as-library -import-objc-header Bridge.h Screen.swift Studio.swift Quick.swift Hardware.swift Theme.swift .build/bridge.o -o "$app/Contents/MacOS/HiScale"
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
