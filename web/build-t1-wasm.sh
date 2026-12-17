#!/bin/sh
# web/build-t1-wasm.sh STAGE1.elf PACKAGE_DIR OUT.wasm
#
# Make the browser's .t1 compiler: the v1.2.2 release's Stage 1 image, translated to a wasm32 module by
# the translator inside a v1.2.2 package (lib/translator.native, target code 1032 = wasm32, the code
# tools/anuvada gives --target wasm32). Nothing is compiled from source here and nothing is downloaded:
# both inputs are release files, checked by sha256 before use.
#
#   STAGE1.elf    sassembly-v1.2.2-stage1.elf from the v1.2.2 release (checked against SHA256SUMS-v1.2.2)
#   PACKAGE_DIR   an unpacked sassembly-native-v1.2.2-<host> package (its lib/translator.native is run)
#   OUT.wasm      the module web/t1.mjs loads (the playground serves it as assets/stage1-v1.2.2.wasm)
#
# Measured 2026-12-17 with the aarch64-macos package: 25,064,690 octets, sha256 4c4fd127…98b8, the same
# octets on a second run and under a different input name (the translation is deterministic). The module's
# imports are env.write, env.finish and env.deadline, all supplied by web/t1.mjs.
set -eu
[ $# -eq 3 ] || { echo "usage: web/build-t1-wasm.sh STAGE1.elf PACKAGE_DIR OUT.wasm" >&2; exit 64; }
elf=$1 pkg=$2 out=$3
STAGE1_SHA=44a90a0b57006bf87830122803b15336c410218d24177eb2ee35e44d15474d25   # SHA256SUMS-v1.2.2
OUT_SHA=4c4fd127055eb5cc0314de6ea93bd48c63b430b13df23b97ead80762f5f298b8     # measured, see above
if command -v sha256sum >/dev/null 2>&1; then sha() { sha256sum "$1" | cut -d' ' -f1; }; else sha() { shasum -a 256 "$1" | cut -d' ' -f1; }; fi
[ "$(sha "$elf")" = "$STAGE1_SHA" ] || { echo "build-t1-wasm: REFUSED - $elf is not the v1.2.2 Stage 1 (sha256 differs)" >&2; exit 1; }
tr=$pkg/lib/translator.native
[ -x "$tr" ] || { echo "build-t1-wasm: REFUSED - no $tr" >&2; exit 1; }
grep -q '^v1\.2\.2' "$pkg/lib/VERSION" 2>/dev/null || { echo "build-t1-wasm: REFUSED - $pkg is not a v1.2.2 package" >&2; exit 1; }
log=$(mktemp "${TMPDIR:-/tmp}/build-t1-wasm.XXXXXX")
trap 'rm -f "$log" "$out.tmp"' EXIT
env -u YANTRA_INPUT_ENTRY YANTRA_INPUT="$elf" YANTRA_INPUT_NAME=stage1.elf YANTRA_INPUT_TRACE=1032 \
    YANTRA_RAM=2684354560 YANTRA_STEPS=10000000000000 "$tr" > "$out.tmp" 2> "$log" || :
grep -q 'status: Some(0)' "$log" && [ -s "$out.tmp" ] || { cat "$log" >&2; echo "build-t1-wasm: REFUSED - the translator refused" >&2; exit 1; }
mv "$out.tmp" "$out"
got=$(sha "$out")
echo "build-t1-wasm: wrote $out ($(wc -c < "$out" | tr -d ' ') octets, sha256 $got)"
[ "$got" = "$OUT_SHA" ] || echo "build-t1-wasm: NOTE - sha256 differs from the measured $OUT_SHA (another host's translator?); test before deploying" >&2
