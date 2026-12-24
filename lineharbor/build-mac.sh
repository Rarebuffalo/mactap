#!/bin/bash
# LineHarbor local smoke test. Modified 2026-12-24. GPL-3.0-or-later.
set -euo pipefail
umask 077
actions=false
if [[ $# -gt 0 ]]; then
    [[ $# == 1 && "$1" == --actions && "${GITHUB_ACTIONS:-}" == true && ( "${GITHUB_EVENT_NAME:-}" == workflow_dispatch || "${GITHUB_EVENT_NAME:-}" == push ) ]] || exit 2
    actions=true
fi
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    echo "Use an Apple silicon Mac and a native terminal." >&2
    exit 2
fi
cd "$(dirname "$0")/.."
[[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ]]
# A real login with no prior product data protects against LaunchServices HOME differences.
[[ "${LINEHARBOR_TEST_ACCOUNT:-}" = YES ]] || { echo "See START-HERE.md. Use a disposable login."; exit 2; }
for prior in "$HOME/Library/Application Support/lineharbor" "$HOME/Library/Caches/lineharbor" "$HOME/Library/LaunchAgents/local.lineharbor.watch.plist"; do
    [[ ! -e "$prior" && ! -L "$prior" ]] || { echo "Existing LineHarbor state. Use a fresh login."; exit 2; }
done
if pgrep -x gyotaku-app >/dev/null || pgrep -x gyotaku >/dev/null; then
    echo "Quit other readers before this smoke test."; exit 2
fi
unset ORT_DYLIB_PATH LINEHARBOR_NO_DOWNLOADS
export MACOSX_DEPLOYMENT_TARGET=14.0
export CARGO_TARGET_DIR="$PWD/target/lineharbor-mac"
mkdir -p "$CARGO_TARGET_DIR"
out="$(mktemp -d "$CARGO_TARGET_DIR/preview.XXXXXX")"
echo "Local evidence directory: $out"
exec > >(tee "$out/smoke.log") 2>&1
sw_vers
uname -m
xcode-select -p
xcodebuild -version
SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
export SDKROOT
echo "SDK path $SDKROOT"
echo "macOS SDK version"
xcrun --sdk macosx --show-sdk-version
echo "Requested target $MACOSX_DEPLOYMENT_TARGET. Builder and metadata do not prove compatibility."
xcrun --sdk macosx --find metal
xcrun --sdk macosx --find metallib
cat > "$out/probe.metal" <<'METAL'
#include <metal_stdlib>
using namespace metal;
kernel void probe(device uint *data [[buffer(0)]], uint id [[thread_position_in_grid]]) {
    data[id] = id;
}
METAL
xcrun --sdk macosx metal -c "$out/probe.metal" -o "$out/probe.air"
xcrun --sdk macosx metallib "$out/probe.air" -o "$out/probe.metallib"
test -s "$out/probe.metallib"
echo "Metal compile and link passed."
rustc -vV | grep -Fx 'host: aarch64-apple-darwin'
rustc --version
if [[ -e .git ]]; then git rev-parse HEAD; git status --short --untracked-files=no; fi
find crates -type f -print | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done > "$out/inputs.sha256"
shasum -a 256 Cargo.lock Cargo.toml lineharbor/* >> "$out/inputs.sha256"
cargo fmt --all -- --check
profile_args=(--locked --workspace)
if $actions; then
    [[ "$(git rev-parse HEAD)" == "$GITHUB_SHA" && -z "$(git status --porcelain)" ]]
    profile_args+=(--profile ci)
fi
cargo test "${profile_args[@]}" -- --skip trashes_through_the_finder
cargo clippy "${profile_args[@]}" -- -D warnings
if $actions; then
    cargo build --locked --workspace --profile ci
    release="$CARGO_TARGET_DIR/ci"
else
    cargo build --locked --workspace --release
    release="$CARGO_TARGET_DIR/release"
fi
bundle="$out/stage/LineHarbor.app"
bin="$bundle/Contents/MacOS"
resources="$bundle/Contents/Resources"
mkdir -p "$bin" "$resources" "$out/LineHarbor.iconset"
cp "$release/gyotaku" "$release/gyotaku-app" "$bin/"
cp lineharbor/Info.plist "$bundle/Contents/"
cp LICENSE START-HERE.md lineharbor/NOTICES.md crates/app/fonts/OFL.txt "$resources/"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" lineharbor/LineHarbor.png --out "$out/LineHarbor.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size*2))" "$((size*2))" lineharbor/LineHarbor.png --out "$out/LineHarbor.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$out/LineHarbor.iconset" -o "$resources/LineHarbor.icns"
# Same runtime and original library hash as the base release job. No upstream app download.
ort=1.28.0
dylib="libonnxruntime.$ort.dylib"
digest=244e53902258550e4b3afc3231c3cf8ba860173fc47a1fb572082ed822e6973f
curl -fsSL --retry 2 --max-time 300 "https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/$ort/microsoft.ml.onnxruntime.$ort.nupkg" -o "$out/runtime.nupkg"
unzip -p "$out/runtime.nupkg" runtimes/osx-arm64/native/libonnxruntime.dylib > "$bin/$dylib"
printf '%s  %s\n' "$digest" "$bin/$dylib" | shasum -a 256 -c -
for notice in LICENSE ThirdPartyNotices.txt; do
    unzip -p "$out/runtime.nupkg" "$notice" > "$resources/ONNX-$notice"
    test -s "$resources/ONNX-$notice"
done
# A local ad hoc signature changes the Mach-O bytes. Always verify Microsoft's original first.
report_deployment() {
    echo "arm64 deployment metadata for ${1##*/}"
    if ! xcrun otool -arch arm64 -l "$1" | awk '
        $1 == "cmd" { active = ($2 == "LC_BUILD_VERSION" || $2 == "LC_VERSION_MIN_MACOSX") }
        active && $1 ~ /^(cmd|platform|minos|version|sdk)$/ { print }
        active && ($1 == "minos" || $1 == "version") { found = 1 }
        END { exit !found }
    '; then
        echo "Deployment metadata unavailable. Inspect manually before compatibility sign-off."
    fi
}
for exe in gyotaku gyotaku-app "$dylib"; do
    lipo "$bin/$exe" -verify_arch arm64
    report_deployment "$bin/$exe"
    codesign --force --sign - "$bin/$exe"
done
codesign --force --sign - "$bundle"
verify_bundle() {
    local path="$1" plist="$1/Contents/Info.plist" file
    plutil -lint "$plist"
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")" = local.lineharbor.preview ]]
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$plist")" = LineHarbor ]]
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")" = gyotaku-app ]]
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$plist")" = LineHarbor.icns ]]
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :LSUIElement' "$plist")" = true ]]
    test -s "$path/Contents/Resources/LineHarbor.icns"
    test -x "$path/Contents/MacOS/gyotaku-app"
    test -x "$path/Contents/MacOS/gyotaku"
    for file in gyotaku gyotaku-app "$dylib"; do
        lipo "$path/Contents/MacOS/$file" -verify_arch arm64
        cmp "$bin/$file" "$path/Contents/MacOS/$file"
        codesign --verify --strict "$path/Contents/MacOS/$file"
    done
    codesign --verify --deep --strict --verbose=2 "$path"
    cmp LICENSE "$path/Contents/Resources/LICENSE"
}
verify_bundle "$bundle"
(cd "$out" && ditto -c -k --keepParent stage/LineHarbor.app LineHarbor-arm64.zip && shasum -a 256 LineHarbor-arm64.zip > app.sha256 && shasum -a 256 -c app.sha256)
profile="$out/package-test"
mkdir -p "$profile/Applications" "$profile/Library/Application Support/lineharbor"
installed="$profile/Applications/LineHarbor.app"
unpack() {
    test ! -e "$installed"
    ditto -x -k "$out/LineHarbor-arm64.zip" "$profile/Applications"
    verify_bundle "$installed"
}
unpack
cli="$installed/Contents/MacOS/gyotaku"
# Exercise this unpacked helper, never a PATH binary or an upstream installer.
bash lineharbor/verify-reader.sh "$cli"
config="$profile/Library/Application Support/lineharbor/config.toml"
printf 'folders = []\npaused = true\n' > "$out/expected.toml"
cp "$out/expected.toml" "$config"
mv "$installed" "$out/prior.app"
unpack
cmp "$config" "$out/expected.toml"
HOME="$profile" "$cli" stats | grep -Fx "index   $profile/Library/Application Support/lineharbor/index.db"
mv "$installed" "$out/removed.app"
test ! -e "$installed"
cmp "$config" "$out/expected.toml"
echo 'PASS local replacement and removal with separate config retained'
unpack
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-check.log"
mkdir -p "$out/UI/Approved/Nested" "$out/UI/Excluded" "$out/UI/Home"
cp lineharbor/ticket.png "$out/UI/Approved/Nested/"
cp lineharbor/revised.png lineharbor/clipboard-only.png lineharbor/ambiguous.png "$out/UI/Excluded/"
if $actions; then
    git diff --exit-code HEAD --
    dest="$PWD/dist/LineHarbor"
    mkdir -p dist
    mkdir "$dest"
    cp -R "$out/UI" "$dest/"
    cp "$out/LineHarbor-arm64.zip" "$out/inputs.sha256" GITHUB-MAC.md START-HERE.md LICENSE "$dest/"
    git archive --format=zip --prefix=LineHarbor-GPL/ -o "$dest/Source.zip" "$GITHUB_SHA"
    printf '%s\n' "$GITHUB_SHA" > "$dest/COMMIT"
    (cd "$dest" && shasum -a 256 LineHarbor-arm64.zip Source.zip inputs.sha256 COMMIT GITHUB-MAC.md START-HERE.md LICENSE UI/Approved/Nested/*.png UI/Excluded/*.png > SHA256SUMS)
    echo "PASS package and CLI only. Interactive Mac checks pending."
    exit 0
fi
# Launch as a user would. Only inspect this exact executable path. Leave it open for the UI pass.
open -n --env "HOME=$out/UI/Home" "$installed"
sleep 8
ps -axww -o pid=,command= | awk -v path="$installed/Contents/MacOS/gyotaku-app" '
  { sub(/^[[:space:]]*[0-9]+[[:space:]]+/, ""); if ($0==path || index($0,path " ")==1) found=1 }
  END { exit !found }'
echo "PASS launch process only. Complete the interactive checks in START-HERE.md using $out/UI."
echo 'No Developer ID, notarization, distribution or UI approval.'
