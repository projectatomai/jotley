#!/bin/zsh
# Mac App Store build: archive, remove Sparkle, export a signed .pkg and verify it.
# The signing config comes from:
#   scripts/configure-signed-build.py macos --environment production --mac-signing-kind app-store \
#     --mac-profile "Jotley Mac App Store" ...
# Upload afterwards with the team App Store Connect key (from Bitwarden Secrets Manager):
#   API_PRIVATE_KEYS_DIR=<temp dir with AuthKey_<id>.p8> xcrun altool --upload-app -f OUTPUT_DIR/export/Jotley.pkg \
#     -t macos --apiKey <id> --apiIssuer <issuer>
# The build number must be higher than every macOS build of the listing. Never submits for review.
set -euo pipefail

usage() {
    print -u2 'Usage: zsh scripts/release-mas.sh BUILD SIGNING_XCCONFIG OUTPUT_DIR'
    exit 2
}
if (( $# != 3 )) || [[ "$1" != <1-> ]]; then usage; fi

build="$1"
config="${2:A}"
output="${3:A}"
repo="${0:A:h:h}"
if [[ "$output" != /Volumes/Expand/* || ! -d /Volumes/Expand || ! -r "$config" || -e "$output" ]]; then
    print -u2 'Use an existing signing config and a fresh output directory on the mounted Expand drive.'
    exit 2
fi
if ! grep -q 'MAC_APP_STORE' "$config"; then
    print -u2 'The signing config is not a Mac App Store config (use --mac-signing-kind app-store).'
    exit 2
fi
profile="$(sed -n 's/^JOTLEY_PROFILE_Jotley = //p' "$config")"
bundle="$(sed -n 's/^JOTLEY_BUNDLE_Jotley = //p' "$config")"
team="$(sed -n 's/^DEVELOPMENT_TEAM = //p' "$config")"
if [[ -z "$profile" || -z "$bundle" || -z "$team" ]]; then
    print -u2 'The signing config needs a Mac App Store provisioning profile, bundle identifier and team.'
    exit 2
fi
mkdir -p "$output/tmp"
export TMPDIR="$output/tmp"
args=(-project "$repo/Jotley.xcodeproj" -configuration Release -xcconfig "$config"
      -derivedDataPath "${JOTLEY_DERIVED_DATA:-$output/DerivedData}")
if [[ -n "${JOTLEY_PACKAGES_PATH:-}" ]]; then
    args+=(-clonedSourcePackagesDirPath "$JOTLEY_PACKAGES_PATH" -disableAutomaticPackageResolution)
fi

archive="$output/Jotley-macOS.xcarchive"
xcodebuild "${args[@]}" -scheme Jotley -destination 'generic/platform=macOS' \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO -archivePath "$archive" archive
app="$archive/Products/Applications/Jotley.app"
info="$app/Contents/Info.plist"
[[ "$(plutil -extract CFBundleVersion raw -o - "$info")" == "$build" ]]
if plutil -extract SUFeedURL raw -o - "$info" >/dev/null 2>&1; then
    print -u2 'The App Store build must not contain Sparkle feed settings.'
    exit 1
fi
if otool -L "$app/Contents/MacOS/Jotley" | grep -q Sparkle; then
    print -u2 'The App Store binary still links Sparkle.'
    exit 1
fi
rm -rf "$app/Contents/Frameworks/Sparkle.framework"

cat > "$output/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key><string>app-store-connect</string>
    <key>destination</key><string>export</string>
    <key>teamID</key><string>$team</string>
    <key>signingStyle</key><string>manual</string>
    <key>signingCertificate</key><string>Apple Distribution</string>
    <key>installerSigningCertificate</key><string>3rd Party Mac Developer Installer</string>
    <key>provisioningProfiles</key>
    <dict><key>$bundle</key><string>$profile</string></dict>
    <key>uploadSymbols</key><true/>
    <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
EOF
xcodebuild -exportArchive -archivePath "$archive" -exportPath "$output/export" \
    -exportOptionsPlist "$output/ExportOptions.plist"
pkg="$output/export/Jotley.pkg"
pkgutil --check-signature "$pkg"

# Verify the signed app inside the package, not only the archive copy.
expanded="$output/pkg-contents"
pkgutil --expand-full "$pkg" "$expanded"
signed="$(find "$expanded" -maxdepth 4 -name Jotley.app -type d | head -1)"
codesign --verify --deep --strict "$signed"
codesign -d --entitlements :- "$signed" > "$output/app-entitlements.plist"
for key in com.apple.security.app-sandbox com.apple.application-identifier; do
    /usr/libexec/PlistBuddy -c "Print :$key" "$output/app-entitlements.plist" >/dev/null
done
for key in com.apple.security.get-task-allow com.apple.security.temporary-exception.mach-lookup.global-name; do
    if /usr/libexec/PlistBuddy -c "Print :$key" "$output/app-entitlements.plist" >/dev/null 2>&1; then
        print -u2 "The App Store build must not have $key."
        exit 1
    fi
done
if [[ -e "$signed/Contents/Frameworks/Sparkle.framework" ]]; then
    print -u2 'The App Store package still contains Sparkle.'
    exit 1
fi
print -r -- "Mac App Store package: $pkg"
