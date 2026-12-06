#!/usr/bin/env bash
# Builds, Developer-ID signs, Apple-notarizes, staples, and packages StarfieldTV.app
# into dist/StarfieldTV.dmg and dist/StarfieldTV-v<version>.dmg for direct macOS distribution.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
APPLE_KEYS_DIR="${APPLE_KEYS_DIR:-$HOME/Documents/dev/AppleKeys}"
ENV_FILE="${APPLE_KEYS_DIR}/apple-signing.env"

if [[ -f "${ENV_FILE}" ]]; then
  # shellcheck source=/dev/null
  source "${ENV_FILE}"
fi

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${REPO_ROOT}/Info.plist")"
OUT_DIR="${REPO_ROOT}/build/macos"
DIST_DIR="${REPO_ROOT}/dist"
VERSIONED_DMG="${DIST_DIR}/StarfieldTV-v${VERSION}.dmg"
CANONICAL_DMG="${DIST_DIR}/StarfieldTV.dmg"

TMP_DIR="$(mktemp -d)"
KC="${TMP_DIR}/starfieldtv-signing.keychain-db"
KPW="$(openssl rand -hex 16)"
ORIG_KCS=$(security list-keychains -d user | tr -d '"')
DMG_STAGING="${TMP_DIR}/dmg-stage"

cleanup() {
  # shellcheck disable=SC2086
  security list-keychains -d user -s ${ORIG_KCS} >/dev/null 2>&1 || true
  security delete-keychain "${KC}" >/dev/null 2>&1 || true
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

# Set up ephemeral signing keychain if Developer ID files are provided via AppleKeys
if [[ -n "${DEVID_PRIVATE_KEY:-}" && -f "${DEVID_PRIVATE_KEY}" ]]; then
  for f in "${DEVID_PRIVATE_KEY}" "${DEVID_CERT}" "${DEVID_INTERMEDIATE}"; do
    [[ -f "$f" ]] || { echo "Error: missing signing file: $f" >&2; exit 1; }
  done
  security create-keychain -p "${KPW}" "${KC}"
  security set-keychain-settings -lut 3600 "${KC}"
  security unlock-keychain -p "${KPW}" "${KC}"
  security import "${DEVID_INTERMEDIATE}" -k "${KC}" -T /usr/bin/codesign >/dev/null
  security import "${DEVID_CERT}" -k "${KC}" -T /usr/bin/codesign >/dev/null
  security import "${DEVID_PRIVATE_KEY}" -k "${KC}" -T /usr/bin/codesign >/dev/null
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "${KPW}" "${KC}" >/dev/null
  # shellcheck disable=SC2086
  security list-keychains -d user -s "${KC}" ${ORIG_KCS}
fi

if [[ -z "${APP_IDENTITY:-}" ]]; then
  APP_IDENTITY="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -n 1)"
fi
[[ -n "${APP_IDENTITY}" ]] || { echo "Error: No Developer ID Application identity found." >&2; exit 1; }

echo "=== 1. Building Universal (arm64 + x86_64) macOS Release ==="
DERIVED_DIR="${OUT_DIR}/DerivedDataRelease"
rm -rf "${DERIVED_DIR}"

xcodebuild \
  -project "${REPO_ROOT}/StarfieldTV.xcodeproj" \
  -scheme "StarfieldTV" \
  -configuration Release \
  -destination "generic/platform=macOS" \
  -derivedDataPath "${DERIVED_DIR}" \
  ARCHS="arm64 x86_64" \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  -quiet build

APP_BUNDLE="${DERIVED_DIR}/Build/Products/Release/StarfieldTV.app"
lipo -info "${APP_BUNDLE}/Contents/MacOS/StarfieldTV"

echo "=== 2. Signing with Developer ID + Hardened Runtime ==="
xattr -cr "${APP_BUNDLE}"
find "${APP_BUNDLE}" -name '._*' -delete

codesign --force --timestamp --options runtime \
  --entitlements "${REPO_ROOT}/StarfieldTV/StarfieldTV-macOS.entitlements" \
  --sign "${APP_IDENTITY}" \
  "${APP_BUNDLE}"

codesign --verify --deep --strict --verbose=2 "${APP_BUNDLE}"

echo "=== 3. Assembling & signing DMG ==="
mkdir -p "${DIST_DIR}" "${DMG_STAGING}"
rm -f "${VERSIONED_DMG}" "${CANONICAL_DMG}"
cp -R "${APP_BUNDLE}" "${DMG_STAGING}/StarfieldTV.app"
ln -s /Applications "${DMG_STAGING}/Applications"

hdiutil create \
  -volname "StarfieldTV v${VERSION}" \
  -srcfolder "${DMG_STAGING}" \
  -ov \
  -format UDZO \
  "${VERSIONED_DMG}"

codesign --force --timestamp --sign "${APP_IDENTITY}" "${VERSIONED_DMG}"

echo "=== 4. Submitting DMG to Apple Notary Service ==="
xcrun notarytool submit "${VERSIONED_DMG}" \
  --key "${APP_STORE_CONNECT_KEY_PATH}" \
  --key-id "${APP_STORE_CONNECT_KEY_ID}" \
  --issuer "${APP_STORE_CONNECT_ISSUER_ID}" \
  --wait

echo "=== 5. Stapling & verifying Gatekeeper ==="
xcrun stapler staple "${VERSIONED_DMG}"
xcrun stapler validate "${VERSIONED_DMG}"

xcrun stapler staple "${APP_BUNDLE}"
xcrun stapler validate "${APP_BUNDLE}"
spctl --assess --type execute --verbose "${APP_BUNDLE}"

cp "${VERSIONED_DMG}" "${CANONICAL_DMG}"
ls -lh "${CANONICAL_DMG}" "${VERSIONED_DMG}"
echo "✓ Notarized DMG ready: ${CANONICAL_DMG}"
