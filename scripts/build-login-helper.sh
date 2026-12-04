#!/bin/bash
set -euo pipefail
helper="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Library/LoginItems/ClipboardLoginHelper.app"
mkdir -p "$helper/Contents/MacOS" "$DERIVED_FILE_DIR/LoginHelperModuleCache"
binaries=()
for architecture in $ARCHS; do
    binary="$DERIVED_FILE_DIR/ClipboardLoginHelper-$architecture"
    xcrun swiftc "$SRCROOT/scripts/LoginHelper.swift" \
        -parse-as-library -swift-version 6 -O \
        -target "$architecture-apple-macos12.0" -sdk "$SDKROOT" \
        -module-cache-path "$DERIVED_FILE_DIR/LoginHelperModuleCache" \
        -o "$binary"
    binaries+=("$binary")
done
xcrun lipo -create "${binaries[@]}" -output "$helper/Contents/MacOS/ClipboardLoginHelper"
cp "$SRCROOT/scripts/LoginHelper-Info.plist" "$helper/Contents/Info.plist"
if [[ "${CODE_SIGNING_ALLOWED:-NO}" != "NO" ]]; then
    codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$helper"
fi
