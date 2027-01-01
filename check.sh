#!/bin/bash
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=26.0
mkdir -p .build
bash make-icon.sh
clang -target arm64-apple-macosx26.0 -fobjc-arc -c Bridge.m -o .build/bridge.o
swiftc -target arm64-apple-macosx26.0 -D TEST -parse-as-library -import-objc-header Bridge.h Screen.swift Studio.swift Quick.swift Hardware.swift Theme.swift Check.swift .build/bridge.o -o .build/test
.build/test "$@"
