#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/text-layout-check
swiftc -module-cache-path .build/clang-cache Sources/Stickers/StickerTextScrollView.swift scripts/check-text-layout/main.swift -o .build/text-layout-check/check
.build/text-layout-check/check
