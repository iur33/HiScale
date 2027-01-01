#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build/Silver.icon/Assets .build/icons
cp Silver.json .build/Silver.icon/icon.json
sips -z 1024 1024 HiScale.png --out .build/Silver.icon/Assets/Panel.png >/dev/null
xcrun actool "$PWD/.build/Silver.icon" --compile "$PWD/.build/icons" --platform macosx --target-device mac --minimum-deployment-target 26.0 --app-icon Silver --output-partial-info-plist "$PWD/.build/silver-info.plist" --output-format human-readable-text
