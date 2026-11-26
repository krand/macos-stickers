#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/space-check
swiftc -module-cache-path .build/clang-cache Sources/Stickers/DesktopSpaces.swift scripts/space-check/main.swift -o .build/space-check/check
.build/space-check/check "$@"
