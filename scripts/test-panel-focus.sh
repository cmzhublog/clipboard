#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/panel-focus-tests
xcrun swiftc -swift-version 6 -default-isolation MainActor \
    -target "$(uname -m)-apple-macos12.0" \
    -module-cache-path .build/panel-focus-tests/ModuleCache \
    Clipboard/Core/Compatibility/Task+Sleep.swift \
    Clipboard/Features/PanelFocusController.swift \
    Tests/PanelFocusChecks.swift \
    -o .build/panel-focus-tests/PanelFocusChecks
.build/panel-focus-tests/PanelFocusChecks
