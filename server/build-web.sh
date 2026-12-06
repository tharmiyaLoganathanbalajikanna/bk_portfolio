#!/usr/bin/env bash
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  if [[ ! -x .flutter-sdk/bin/flutter ]]; then
    git clone --depth 1 --branch 3.44.1 https://github.com/flutter/flutter.git .flutter-sdk
  fi
  export PATH="$PWD/.flutter-sdk/bin:$PATH"
fi

flutter config --no-analytics
flutter pub get
flutter build web --release --no-pub --no-web-resources-cdn
