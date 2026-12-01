set shell := ["zsh", "-eu", "-o", "pipefail", "-c"]

# Default target runs the full 4-stage deterministic verification gate
default: verify

# Stage 4 Deterministic Verification Gate (all 4 checks in strict order)
verify: lint metal test oracle
    @echo "✓ All Karesansui verification gates passed."

# 1. Static Lint
lint:
    swiftlint --strict

# 2. Offline Metal Compilation
metal:
    @xcodebuild -showComponent MetalToolchain >/dev/null 2>&1 || true
    @xcrun --kill-cache
    xcrun -sdk macosx metal -Wall -Werror -std=metal3.1 Sources/ComputeMetal/*.metal -o /tmp/karesansui_verify.air

# 3. Strict C17 + Swift 6 Build & Sanitizer Tests
test:
    swift test -Xcc -Wall -Xcc -Wextra -Xcc -Werror -Xcc -Wconversion --sanitize=address --sanitize=undefined

# 4. Python Ground-Truth & Clean-Room Oracle
oracle:
    python3 tools/verify_oracle.py

# Build release Karesansui.app + karesansui-cli drag-and-drop macOS DMG installer
dmg:
    ./tools/package_dmg.sh

# Clean build artifacts
clean:
    swift package clean
    rm -rf /tmp/karesansui_verify.air dist
