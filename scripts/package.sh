#!/bin/bash
# Build the Hush .app bundle from the Swift package and zip it for distribution.
# Runs on a macOS runner (GitHub Actions). Requires: swift, codesign, ditto.
# Optional (macOS only): sips + iconutil for the .icns app icon.
set -euo pipefail

VERSION="${VERSION:-1.0.0}"
APP="Hush.app"
ZIP="Hush-${VERSION}.zip"

echo "==> environment"
swift --version 2>&1 || echo "::error::swift not on PATH"
xcode-select -p 2>&1 || true

echo "==> swift build"
# Capture the build log so failures can be surfaced as annotations
# (the raw Actions log is not always reachable from here).
set +e
swift build -c release > build.log 2>&1
BUILD_STATUS=$?
set -e
if [ "$BUILD_STATUS" -ne 0 ]; then
  echo "=== SWIFT BUILD FAILED (exit ${BUILD_STATUS}) ==="
  grep -E "error:" build.log | head -40 | while IFS= read -r line; do
    echo "::error::${line}"
  done
  echo "=== last 40 lines of build.log ==="
  tail -40 build.log
  exit "$BUILD_STATUS"
fi
echo "==> swift build OK"

echo "==> assembling ${APP}"
rm -rf "${APP}" "${ZIP}"
mkdir -p "${APP}/Contents/MacOS" "${APP}/Contents/Resources"
cp ".build/release/Hush" "${APP}/Contents/MacOS/Hush"

# Info.plist
cp "Resources/Info.plist" "${APP}/Contents/Info.plist"

# Bundled tracks + manifest (may be empty on the first build)
cp "Resources/tracks.json" "${APP}/Contents/Resources/tracks.json"
mkdir -p "${APP}/Contents/Resources/Tracks"
if ls Resources/Tracks/*.m4a >/dev/null 2>&1; then
  cp Resources/Tracks/*.m4a "${APP}/Contents/Resources/Tracks/"
fi

# App icon (.icns) from the 1024px PNG, when the macOS tools are available.
# Non-fatal: a failed icon must not break the build.
if command -v iconutil >/dev/null 2>&1 && command -v sips >/dev/null 2>&1; then
  echo "==> generating AppIcon.icns"
  (
    set -e
    ICONSET="AppIcon.iconset"
    rm -rf "${ICONSET}"
    mkdir -p "${ICONSET}"
    sips -z 16 16   Resources/AppIcon.png --out "${ICONSET}/icon_16x16.png" >/dev/null
    sips -z 32 32   Resources/AppIcon.png --out "${ICONSET}/icon_16x16@2x.png" >/dev/null
    sips -z 32 32   Resources/AppIcon.png --out "${ICONSET}/icon_32x32.png" >/dev/null
    sips -z 64 64   Resources/AppIcon.png --out "${ICONSET}/icon_32x32@2x.png" >/dev/null
    sips -z 128 128 Resources/AppIcon.png --out "${ICONSET}/icon_128x128.png" >/dev/null
    sips -z 256 256 Resources/AppIcon.png --out "${ICONSET}/icon_128x128@2x.png" >/dev/null
    sips -z 256 256 Resources/AppIcon.png --out "${ICONSET}/icon_256x256.png" >/dev/null
    sips -z 512 512 Resources/AppIcon.png --out "${ICONSET}/icon_256x256@2x.png" >/dev/null
    sips -z 512 512 Resources/AppIcon.png --out "${ICONSET}/icon_512x512.png" >/dev/null
    sips -z 1024 1024 Resources/AppIcon.png --out "${ICONSET}/icon_512x512@2x.png" >/dev/null
    iconutil -c icns "${ICONSET}" -o "${APP}/Contents/Resources/AppIcon.icns"
    rm -rf "${ICONSET}"
  ) || echo "::warning::AppIcon.icns generation failed, continuing without it"
else
  echo "==> iconutil/sips not available, skipping .icns"
fi

echo "==> ad-hoc codesign"
codesign --force --deep --sign - "${APP}"
codesign --verify --verbose "${APP}" || true

echo "==> zipping ${ZIP}"
ditto -c -k --keepParent "${APP}" "${ZIP}"

echo "==> bundle contents"
find "${APP}" -type f | sort
ls -la "${ZIP}"
