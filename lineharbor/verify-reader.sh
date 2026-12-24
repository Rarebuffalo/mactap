#!/bin/bash
# Modified for LineHarbor on 2026-12-22. GPL-3.0-or-later.
# All configured paths belong to this invocation. No existing user profile is used.
set -euo pipefail
umask 077
tool="${1:?absolute path to the candidate executable}"
[[ "$tool" = /* && -x "$tool" ]]
here="$(cd "$(dirname "$0")" && pwd -P)"
root="$(mktemp -d "${TMPDIR:-/tmp}/lineharbor-reader.XXXXXX")"
root="$(cd "$root" && pwd -P)"
export HOME="$root/home" XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache"
mkdir -p "$HOME" "$root/approved/Nested" "$root/outside"
unset ORT_DYLIB_PATH LINEHARBOR_NO_DOWNLOADS
case "$(uname -s)" in
 Darwin) data="$HOME/Library/Application Support/lineharbor"; conf="$data";;
 Linux) data="$XDG_DATA_HOME/lineharbor"; conf="$XDG_CONFIG_HOME/lineharbor";;
 *) exit 2;;
esac
echo "Isolated QA at $root"
"$tool" --version | grep -E '^gyotaku [0-9]'
"$tool" stats > "$root/stats"
grep -Fx "index   $data/index.db" "$root/stats"
grep -Fx "shots   0 searchable, 0 looked at" "$root/stats"
test ! -e "$data/models"
# Verify the disabled-fetch boundary before provisioning.
if LINEHARBOR_NO_DOWNLOADS=1 "$tool" ocr "$here/ticket.png" >"$root/cold" 2>&1; then exit 1; fi
grep -q 'asset downloads disabled' "$root/cold"
check_hash() { printf '%s  %s\n' "$1" "$2" | shasum -a 256 -c -; }
if [[ "$(uname -s)" = Linux ]]; then
    # Cloud runners cannot use the embedded HTTP client. Check the exact pins before use.
    assets="${2:?Linux fixture cache}"
    mkdir -p "$data/runtime" "$data/models"
    check_hash 1461ef7cc3d9e49982591721683cc3e3a55580aeca9a5254e7aac47b75ee4bab "$assets/libonnxruntime.so.1.28.0"
    cp "$assets/libonnxruntime.so.1.28.0" "$data/runtime/"
    cp "$assets/PP-OCRv6_det_tiny.onnx" "$assets/PP-OCRv6_rec_small.onnx" "$data/models/"
else
    echo 'Online setup using bundled runtime and first-run OCR model downloads'
    "$tool" ocr "$here/ticket.png" --threads 2 > "$root/first"
    grep -Fx 'Ticket HARBOR 7284' "$root/first"
    test ! -e "$data/runtime"
fi
check_hash f42c0fbd294d95eac1a550e131b277dac97462c8025fa4b6c3cec1b7894bd3d5 "$data/models/PP-OCRv6_det_tiny.onnx"
check_hash 6f327246b50388f3c176ae304bd95767ea6dc0c9ae92153ef8cbe210b3c14884 "$data/models/PP-OCRv6_rec_small.onnx"
export LINEHARBOR_NO_DOWNLOADS=1
echo 'Warm pass with asset fetch disabled'
"$tool" ocr "$here/ticket.png" --threads 2 > "$root/recognized"
grep -Fx 'Ticket HARBOR 7284' "$root/recognized"
grep -Fx 'Second note is private' "$root/recognized"
mkdir -p "$conf"
cp "$here/revised.png" "$root/outside/secret.png"
cp "$here/clipboard-only.png" "$root/outside/clipboard.png"
ln -s "$root/outside/secret.png" "$root/approved/linked.png"
cp "$here/ticket.png" "$root/approved/Nested/event.png"
printf 'folders = ["%s"]\nclipboard = true\nclipboard_folder = "%s"\n' "$root/approved" "$root/outside" > "$conf/config.toml"
if "$tool" clipboard-incoming "$root/outside" < "$here/clipboard-only.png" >"$root/import" 2>&1; then exit 1; fi
grep -qi 'unrecognized subcommand' "$root/import"
"$tool" index --threads 2
"$tool" index --threads 2 > "$root/reindex" 2>&1
grep -F '0 new' "$root/reindex"
"$tool" stats | grep -Fx 'shots   1 searchable, 1 looked at'
test "$("$tool" match-line HARBOR)" = 'Ticket HARBOR 7284'
"$tool" search HARBOR | grep -Fx "$root/approved/Nested/event.png"
reject() {
    if "$tool" match-line "$1" >"$root/refused" 2>"$root/reason"; then
        echo "FAIL: unexpectedly accepted query $1" >&2
        cat "$root/refused" >&2
        exit 1
    fi
    test ! -s "$root/refused" || { echo "FAIL: refused query $1 emitted text" >&2; exit 1; }
    grep -Fq "$2" "$root/reason" || { echo "FAIL: query $1 expected refusal $2" >&2; cat "$root/reason" >&2; exit 1; }
}
reject OCEAN 'no exact result'
reject CORAL 'no exact result'
reject 'harbor private' 'choose a more specific line'
echo 'PASS scope, copy, legacy config, link exclusion and idempotent scan'
echo 'Check the exact words in the synthetic ambiguous fixture before file watching'
"$tool" ocr "$here/ambiguous.png" --threads 2 > "$root/ambiguous-ocr"
cat "$root/ambiguous-ocr"
grep -Fx 'Ticket HARBOR 7350' "$root/ambiguous-ocr"
"$tool" watch --threads 2 > "$root/reader.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true' EXIT
wait_for() {
    for _ in {1..90}; do
        kill -0 "$pid" || { cat "$root/reader.log"; exit 1; }
        if "$@"; then return; fi
        sleep 1
    done
    echo "FAIL: timed out waiting for $*" >&2
    cat "$root/reader.log"
    echo "Current synthetic fixture state:"
    "$tool" stats || true
    for q in HARBOR OCEAN 7350; do
        echo "Query: $q"
        "$tool" search "$q" || true
        "$tool" match-line "$q" || true
    done
    echo "Recognized ambiguous fixture:"
    "$tool" ocr "$here/ambiguous.png" --threads 2 || true
    exit 1
}
line_equals() { [[ "$("$tool" match-line "$1" 2>/dev/null)" = "$2" ]]; }
gone() { local result; result=$("$tool" search "$1") || return 1; [[ -z "$result" ]]; }
wait_for grep -q 'watching ' "$root/reader.log"
write_config() {
    printf 'folders = %s\npaused = %s\nclipboard = true\nclipboard_folder = "%s"\n' "$1" "$2" "$root/outside" > "$conf/next.toml"
    mv "$conf/next.toml" "$conf/config.toml"
}
selected="[\"$root/approved\"]"
write_config "$selected" true
wait_for grep -q '^paused' "$data/reader.status"
sleep 2
cp "$here/revised.png" "$root/approved/Nested/event.png"
wait_for grep -q '^paused, ' "$data/reader.status"
reject OCEAN 'no exact result'
reject CORAL 'no exact result'
write_config "$selected" false
wait_for line_equals OCEAN 'Ticket OCEAN 9412'
reject HARBOR 'no exact result'
cp "$here/ambiguous.png" "$root/approved/dual.png"
wait_for line_equals 7350 'Ticket HARBOR 7350'
reject HARBOR 'choose a more specific line'
mv "$root/approved/dual.png" "$root/outside/dual.png"
wait_for gone HARBOR
write_config '[]' false
wait_for gone OCEAN
"$tool" stats | grep -Fx 'shots   0 searchable, 0 looked at'
echo 'PASS pause, resume, config reload and removal of folder scope'
cmp "$root/approved/Nested/event.png" "$here/revised.png"
cmp "$root/outside/dual.png" "$here/ambiguous.png"
cmp "$root/outside/secret.png" "$here/revised.png"
cmp "$root/outside/clipboard.png" "$here/clipboard-only.png"
echo 'PASS replacement, addition, ambiguity, removal and unchanged image bytes'
