#!/bin/sh
set -eu
command -v xcodegen >/dev/null || { echo 'Install XcodeGen: brew install xcodegen'; exit 1; }
cd "$(dirname "$0")"
if [ ! -f Config/Secrets.xcconfig ]; then
    cp Config/Secrets.xcconfig.example Config/Secrets.xcconfig
fi
xcodegen generate
