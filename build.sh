#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Q音增评助手"
VERSION="1.0.2"
DMG_NAME="qycomment-mac-${VERSION}.dmg"
BUILD_DIR="build"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"
DMG_STAGE="${BUILD_DIR}/dmg_stage"

rm -rf "${BUILD_DIR}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources" "${DMG_STAGE}"

SWIFT_FILES=(
  Sources/Models.swift
  Sources/RankClient.swift
  Sources/AccountSession.swift
  Sources/CommentEngine.swift
  Sources/Theme.swift
  Sources/MainWindowController.swift
  Sources/main.swift
)

SDK_PATH="$(xcrun --show-sdk-path --sdk macosx)"
echo "Using macOS SDK: ${SDK_PATH}"

echo "[1/5] Compiling arm64 slice..."
swiftc -swift-version 5 -O \
  -target arm64-apple-macosx11.0 \
  -sdk "${SDK_PATH}" \
  -framework Cocoa -framework WebKit -framework Foundation -framework UniformTypeIdentifiers \
  "${SWIFT_FILES[@]}" \
  -o "${BUILD_DIR}/qycomment-arm64"

echo "[2/5] Compiling x86_64 slice..."
swiftc -swift-version 5 -O \
  -target x86_64-apple-macosx11.0 \
  -sdk "${SDK_PATH}" \
  -framework Cocoa -framework WebKit -framework Foundation -framework UniformTypeIdentifiers \
  "${SWIFT_FILES[@]}" \
  -o "${BUILD_DIR}/qycomment-x86_64"

echo "[3/5] Creating Universal binary (arm64 + x86_64)..."
lipo -create \
  "${BUILD_DIR}/qycomment-arm64" \
  "${BUILD_DIR}/qycomment-x86_64" \
  -output "${APP_BUNDLE}/Contents/MacOS/qycomment"
chmod +x "${APP_BUNDLE}/Contents/MacOS/qycomment"

echo "[4/5] Copying bundle resources & ad-hoc signing..."
cp Resources/Info.plist "${APP_BUNDLE}/Contents/Info.plist"
cp Resources/icon.icns "${APP_BUNDLE}/Contents/Resources/icon.icns"
cp Resources/logo.png "${APP_BUNDLE}/Contents/Resources/logo.png"
cp Resources/automation.js "${APP_BUNDLE}/Contents/Resources/automation.js"
cp Resources/copy_default.txt "${APP_BUNDLE}/Contents/Resources/copy_default.txt"

codesign --force --deep --sign - "${APP_BUNDLE}"
codesign --verify --deep --strict --verbose=2 "${APP_BUNDLE}"

echo "[5/5] Packaging ${DMG_NAME}..."
cp -R "${APP_BUNDLE}" "${DMG_STAGE}/"
cp "Resources/首次打不开说明.txt" "${DMG_STAGE}/首次打不开说明.txt"
ln -s /Applications "${DMG_STAGE}/Applications"
hdiutil create \
  -volname "${APP_NAME}" \
  -srcfolder "${DMG_STAGE}" \
  -ov -format UDZO \
  "${BUILD_DIR}/${DMG_NAME}"

echo "Done! Output:"
ls -lh "${BUILD_DIR}/${DMG_NAME}"
file "${APP_BUNDLE}/Contents/MacOS/qycomment"
