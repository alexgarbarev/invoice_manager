#!/usr/bin/env bash
# Build the macOS app, signed ad-hoc — ready to share without an Apple
# Developer account or notarization.
#
#   tool/build_macos.sh [extra `flutter build macos` args]
#
# Outputs:
#   build/macos/Build/Products/Release/invoice_manager.app
#   build/invoice_manager_macos.zip   (distribution archive)
#
# Ad-hoc signing is not notarized by Apple. On another Mac the first launch
# will be blocked by Gatekeeper; the recipient should either right-click ->
# Open, or run:
#   xattr -dr com.apple.quarantine invoice_manager.app
set -euo pipefail
cd "$(dirname "$0")/.."

flutter build macos --release "$@"

APP="build/macos/Build/Products/Release/invoice_manager.app"
ENTITLEMENTS="macos/Runner/Release.entitlements"

# Re-sign ad-hoc inside-out so the result is deterministic regardless of any
# real signing identities in the keychain: loose dylibs first, then framework
# bundles, then the app itself (keeping the sandbox entitlements).
find "$APP/Contents/Frameworks" -name "*.dylib" -exec codesign --force --sign - {} +
find "$APP/Contents/Frameworks" -name "*.framework" -prune -exec codesign --force --sign - {} +
codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP"

codesign --verify --deep --strict --verbose=1 "$APP"
# Note: no `codesign -dv | grep -q` here — under `pipefail`, grep -q exits
# early, codesign gets SIGPIPE, and the pipeline fails even on a match.
CODESIGN_INFO="$(codesign -dv "$APP" 2>&1 || true)"
case "$CODESIGN_INFO" in
  *"Signature=adhoc"*) ;;
  *)
    echo "ERROR: $APP is not ad-hoc signed" >&2
    exit 1
    ;;
esac

rm -f build/invoice_manager_macos.zip
ditto -c -k --keepParent "$APP" build/invoice_manager_macos.zip

echo
echo "Built: $APP"
echo "Zip:   build/invoice_manager_macos.zip"
echo "Recipient setup (first launch): xattr -dr com.apple.quarantine invoice_manager.app"
