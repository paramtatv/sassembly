#!/usr/bin/env bash
# run as `sh tools/...` (dash) too: this file needs bash — re-exec under it
{ [ -n "${BASH_VERSION:-}" ] && ! shopt -oq posix; } || exec bash "$0" "$@"  # bash --posix (macOS sh) rejects < <(...)
# t1-build.sh — THE EVERYDAY BUILD (owner order): t1_image's arguments, Stage 1's compiler,
# natively where a native Stage 1 exists.
#
#   tools/t1-build.sh [--spec-root D] [--compiler D] [--load F.t1]... --entry MODULE ROUTINE -o OUT.elf
#               [--gate [--input F] [--files DIR] [--native-steps N] [--steps N]
#                       [--accept-divergence REASON] [--no-predict]] [F.t1 ...]
#
# THE DIFFERENTIAL GATE (W-381, V123 row 19; opt-in: --gate or T1_BUILD_GATE=1; without it nothing below
# happens and the build is as before). The built image runs on BOTH engines, native (T1_RUN_REQUIRE_NATIVE=1
# tools/t1-run.sh, YANTRA_STEPS = --native-steps, default 400000000000) and the interpreter
# (tools/t1-interp/yantra-run, YANTRA_STEPS = --steps, default $YANTRA_STEPS or 1000000), same ARG0, cwd,
# stdin and YANTRA_INPUT (--input F), same --files DIR. They AGREE when both finish with one status
# (cut to 48 bits) and the same stdout octets, or both refuse with one halt line and the same stdout.
# Both engines must report one source stamp first. AGREED: the image is written, with OUT.provenance.
# Otherwise REFUSED, exit 97: the image is left at OUT.refused (not executable), never at OUT; a device,
# FIFO or symlink to one at -o gets nothing (withheld). --accept-divergence REASON writes it anyway
# (ACCEPTED; UNCHECKED with --no-predict, which runs neither engine). Exit 77: could not run (an engine,
# TMPDIR, sha256, no native target), nothing written. The other gate flags without --gate: exit 64.
# T1_GATE_NATIVE / T1_GATE_INTERP replace the runners, only under LANDCTL_TEST=1 (fixtures).
# Suite: native suite sadhana r04s/w381-gate (lands as the next car).
#
# THE SOURCES ARE EXACTLY WHAT t1_image COMPILES: its positionals (`--load` only feeds
# t1_image's interpreter). With no positional, the `--load` files are the sources. A module
# such as अष्टक that a source imports but no source declares is NOT packed: the Stage 1
# rung resolves it as t1_image does, and packing it changes the image (measured on the
# Uru kernel at 3e245f49: 22,976 octets alone, equal to t1_image's; 26,270 with अष्टक).
# `--compiler D` names the compiler's .t1 sources (default $SAS/crates/sadhana-t1/src) and `--spec-root D`
# the spec tree its build reads (default $SAS/spec), as for t1_image. BOTH TAKE EFFECT: they enter the
# compiler key (t1-native-lib.sh compiler_key), so a different compiler or spec is a different Stage 1,
# built from them; the t1_image route and the cold Stage 1 build pass them on. A missing or unusable
# directory is REFUSED (exit 1) before anything runs — never a silent fall back to the default
# (tools/check-t1-build-flags.sh holds both negative controls). A Stage 1 for a non-default spec root
# is never made from the seed chain (the seed's tables are baked in): cache or T1_BUILD_COLD only.
#
# THE ROUTE, first that can run (printed on stderr):
#   native    the host's translation of Stage 1 (x86-64 / aarch64 Linux, x86-64 / arm64
#             macOS) by tools/native-spike/t1/anuvada.t1;
#   yantra    Stage 1 under yantra-run;
#   t1_image  t1_image itself (no Stage 1 could be had).
# Stage 1 and its translations are CACHED as tools/t1-native-lib.sh describes (keys name the
# sources, never a host binary: a cache seeded from another host is still never stale).
# A missing Stage 1 (a new compiler key) is made NATIVELY from a trusted earlier image: P(corpus) = A,
# A(corpus) = B, B(corpus) = C, B == C, in seconds; t1_image's cold 25-70 minutes (2,423 s measured on
# ubuntu-local) only with T1_BUILD_COLD=1. A missing translation, seconds.
#
# Stage 1 runs with YANTRA_INPUT = the packed sources and YANTRA_INPUT_ENTRY = "MODULE ROUTINE";
# its sink's ELF is cut out exactly as tools/fixpoint.sh does; any status but 1200 is refused.
#
# env: SAS              the Sassembly checkout whose compiler is used (default: this one)
#      SAS_BIN          where yantra-run and t1_image are (default: $SAS/target/release)
#      T1_BUILD_ROUTE   native | yantra | t1_image: force a route
#      T1_BUILD_CACHED_ONLY=1  never build Stage 1 or a translation; exit 77 if absent
#                       (the compile route only: the --gate engine runs translate their fresh image as any run does)
#      T1_BUILD_COLD=1  allow the COLD builds (t1_image for Stage 1, or for the program). Without it a missing Stage 1 is made
#                       natively from a trusted earlier image (t1-native-lib.sh stage1_native: seconds), or exit 77
#      T1_STAGE1_SEED   that trusted earlier image, by hand (default: the recorded image, else a pinned ancestor's)
#      T1_BUILD_GATE=1  the same as --gate (unset, empty or 0: no gate; any other value is exit 64)
set -uo pipefail
# the REAL directory of this script (follow symlinks; readlink -f is absent on old macOS): a symlinked
# or copied script must find its lib or REFUSE (exit 2), never carry on without the switches
self=$0
while [ -L "$self" ]; do
    d=$(cd -P "$(dirname "$self")" && pwd -P) || exit 2
    l=$(readlink "$self") || exit 2
    case $l in /*) self=$l ;; *) self=$d/$l ;; esac
done
HERE=$(cd -P "$(dirname "$self")" && pwd -P) || { echo "$(basename "$0"): cannot resolve its own directory" >&2; exit 2; }
ROOT=$(dirname "$HERE")
SAS=${SAS:-$ROOT}
BIN=${SAS_BIN:-$SAS/target/release}
. "$HERE/t1-native-lib.sh" || { echo "$(basename "$0"): REFUSED — cannot load $HERE/t1-native-lib.sh" >&2; exit 2; }
type validate_switches >/dev/null 2>&1 || { echo "$(basename "$0"): REFUSED — $HERE/t1-native-lib.sh defines no validate_switches" >&2; exit 2; }
validate_switches   # every switch, up front, in THIS shell: a bad value is exit 64 whatever branch or subshell would read it

say() { echo "t1-build: $*" >&2; }
die() { echo "t1-build: REFUSED — $*" >&2; exit 1; }
# BEGIN relay_refusal
# G0N-D1601: Stage 1 names the refusal in marker 234 (shrinkhala.t1, स्वपरीक्षास्वप्रतिबिम्बम्): stage,
# exit, line, aksara (LE32 each), then the first failed module's name and the reason, each LE32 length +
# octets, ending the sink (its last octet may be the halt's). D1601c: the sink is relayed only up to the
# start of the validated 234 record (max 2000 octets), so the raw record never reaches the console;
# C14: a bounded-valid marker-235 site record (u32le length <= 2000 + octets) is stripped likewise;
# its text is relayed as one decoded `t1-build: SITE <text>` line (tools/t1tests/refuse.sh); marker 233 sits before it, and
# tools/selfcheck/build-refuse.sh reads it from the relay. No valid 234
# record: the old 2000-octet relay. Args: sink status. Writes the relay and the REFUSED line to stdout.
relay_refusal() {
    local sink=$1 st=${2:-} off=2000 line="" res sf rf cf
    if [ -n "$st" ]; then
        # POSIX od + awk record walker (no python): awk prints the cut offset, then the site / refusal lines as printf formats
        # of octal escapes ("S <fmt>", "R <fmt>"), so UTF-8 text reaches the console octet-for-octet (invalid UTF-8 -> U+FFFD)
        res=$(LC_ALL=C od -An -v -tu1 "$sink" 2>/dev/null | LC_ALL=C awk -v status="$st" '
function u32(p) { return b[p] + 256 * b[p + 1] + 65536 * b[p + 2] + 16777216 * b[p + 3] }
function esc(c) { return sprintf("\\%03o", c) }
function lit(c) { return (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 32 || c == 58 || c == 46 || c == 45 }
# decode b[s..e-1] as UTF-8 (Python rules; invalid subpart -> U+FFFD); sets BAD on invalid, NP on a non-printable code point
function dec(s, e,  i, c, n, lo, hi, k, ok, x, l, h, cp, r) {
    r = ""; BAD = 0; NP = 0; i = s
    while (i < e) {
        c = b[i]
        if (c < 128) { if (c < 32 || c == 127) NP = 1; r = r (lit(c) ? sprintf("%c", c) : esc(c)); i++; continue }
        if (c >= 194 && c <= 223) { n = 1; lo = 128; hi = 191 }
        else if (c == 224) { n = 2; lo = 160; hi = 191 }
        else if (c == 237) { n = 2; lo = 128; hi = 159 }
        else if (c >= 225 && c <= 239) { n = 2; lo = 128; hi = 191 }
        else if (c == 240) { n = 3; lo = 144; hi = 191 }
        else if (c >= 241 && c <= 243) { n = 3; lo = 128; hi = 191 }
        else if (c == 244) { n = 3; lo = 128; hi = 143 }
        else { BAD = 1; r = r "\\357\\277\\275"; i++; continue }
        ok = 1
        for (k = 1; k <= n; k++) {
            if (i + k >= e) { ok = 0; break }
            x = b[i + k]; l = (k == 1) ? lo : 128; h = (k == 1) ? hi : 191
            if (x < l || x > h) { ok = 0; break }
        }
        if (!ok) { BAD = 1; r = r "\\357\\277\\275"; i += k; continue }
        if (n == 1) cp = (c - 192) * 64 + (b[i + 1] - 128)
        else if (n == 2) cp = (c - 224) * 4096 + (b[i + 1] - 128) * 64 + (b[i + 2] - 128)
        else cp = (c - 240) * 262144 + (b[i + 1] - 128) * 4096 + (b[i + 2] - 128) * 64 + (b[i + 3] - 128)
        # Python str.isprintable false classes (Cc Cf Zs Zl Zp Co and noncharacters); unassigned code points are not detected
        if ((cp >= 128 && cp <= 160) || cp == 173 || (cp >= 1536 && cp <= 1541) || cp == 1564 || cp == 1757 || cp == 1807 || cp == 2274 || cp == 5760 || cp == 6158 || (cp >= 8192 && cp <= 8207) || (cp >= 8232 && cp <= 8239) || (cp >= 8287 && cp <= 8303) || cp == 12288 || (cp >= 57344 && cp <= 63743) || (cp >= 64976 && cp <= 65007) || cp == 65279 || (cp >= 65529 && cp <= 65531) || cp % 65536 >= 65534 || (cp >= 917504 && cp <= 921599) || cp >= 983040 || cp == 69821 || cp == 69837 || (cp >= 113824 && cp <= 113827) || (cp >= 119155 && cp <= 119162)) NP = 1
        for (k = 0; k <= n; k++) r = r esc(b[i + k])
        i += n + 1
    }
    return r
}
{ for (i = 1; i <= NF; i++) b[n++] = $i + 0 }
END {
    if (status !~ /^[+-]?[0-9]+$/) exit 1
    st = status + 0; found = 0; I = n
    for (k = n - 1; k >= 0; k--) {
        if (b[k] != 234) continue
        j = k + 1
        if (j + 20 > n) continue
        stage = u32(j); ex = u32(j + 4); ln = u32(j + 8); ak = u32(j + 12); nl = u32(j + 16); j += 20
        if (stage < 1 || stage > 9 || ex != st || j + nl + 4 > n) continue
        ns = j; j += nl; rl = u32(j); j += 4
        if (j + rl > n) continue
        rs = j; j += rl
        if (n - j > 1) continue
        found = 1; I = k; break
    }
    off = I; site = 0
    for (k = I - 1; k >= 0; k--) {
        if (b[k] == 235 && k + 5 <= I) {
            sl = u32(k + 1)
            if (sl <= 2000 && (k + 5 + sl == I || (!found && k + 5 + sl == I - 1))) { off = k; site = 1; ss = k + 5; break }
        }
    }
    if (!found && off == I) exit 1
    printf "%d\n", off
    if (site) { t = dec(ss, ss + sl); if (!BAD && !NP) print "S t1-build: SITE " t }
    # trace-3 cause record (marker 233, exit + shape LE32) ends exactly where the site (or the 234 record) starts; it names the
    # Refusal variant of the first failed source: exit 11 = सङ्कलनवर्गविरोधभेद = Refusal::FileMismatch of the oracle (V-005)
    if (off >= 9 && b[off - 9] == 233) {
        cex = u32(off - 8); csh = u32(off - 4)
        printf "C t1-build: CAUSE %s (first failed exit %.0f shape %.0f)\n", (cex == 11 ? "FileMismatch" : "exit " cex), cex, csh
    }
    if (found) {
        nm = nl ? dec(ns, ns + nl) : "?"; rn = rl ? dec(rs, rs + rl) : "?"
        printf "R t1-build: REFUSED %s:%.0f:%.0f %s (exit %.0f stage %.0f)\n", nm, ln, ak, rn, ex, stage
    }
}' || true)
        if [ -n "$res" ]; then
            off=$(printf '%s\n' "$res" | sed -n 1p)
            sf=$(printf '%s\n' "$res" | sed -n 's/^S //p')
            rf=$(printf '%s\n' "$res" | sed -n 's/^R //p')
            cf=$(printf '%s\n' "$res" | sed -n 's/^C //p')
            [ -z "$sf" ] || line=$(printf "$sf")
            if [ -n "$cf" ]; then
                [ -z "$line" ] || line="$line
"
                line=$line$(printf "$cf")
            fi
            if [ -n "$rf" ]; then
                [ -z "$line" ] || line="$line
"
                line=$line$(printf "$rf")
            fi
            [ "$off" -gt 2000 ] && off=2000
        fi
    fi
    # RCA-N2A: a bare Stage-1 halt 0x400 (1024) = record region full (cap वाटक्षेत्रसीमा 536870913 B, ir.t1
    # रचनाक्षेत्रपूर्णतानिषेधः); it writes no 234 record, so name it unless a REFUSED line already did
    if [ "$st" = 1024 ]; then
        case "$line" in
            *REFUSED*) ;;
            *) [ -z "$line" ] || line="$line
"
               line="${line}t1-build: record region full (cap 536870913 B)" ;;
        esac
    fi
    head -c "$off" "$sink"
    [ -z "$line" ] || printf '%s\n' "$line"
}
# END relay_refusal

cannot() { echo "CANNOT RUN: $*" >&2; exit 77; }

# a flag's directory, absolute, or REFUSED: never an empty or missing value taken as the default
flag_dir() {
    [ -n "$2" ] || die "$1 needs a directory"
    [ -d "$2" ] || die "$1 $2: no such directory"
    (cd -P "$2" && pwd -P) || die "$1 $2: cannot enter it"
}
usage64() { echo "t1-build: $*" >&2; exit 64; }
loads=(); srcs=(); out=; mod=; rtn=; etext=
gate=; gflag=; nopred=; accept=; accept_set=; input=; files=; nsteps=; isteps=
while [ $# -gt 0 ]; do
    case $1 in
        --compiler|--spec-root)
            [ $# -ge 2 ] || die "$1 needs a directory"
            case $2 in -*) die "$1 needs a directory, not the flag $2" ;; esac
            d=$(flag_dir "$1" "$2") || exit 1
            if [ "$1" = --compiler ]; then T1_COMPILER_SRC=$d; else T1_SPEC_ROOT=$d; fi
            shift 2 ;;
        --load) loads+=("$2"); shift 2 ;;
        --entry) mod=$2; rtn=$3; shift 3 ;;
        --emit-text) etext=$2; shift 2 ;;   # C26a: keep the raw sink (module TEXT at trace level 2), no ELF
        -o) out=$2; shift 2 ;;
        --gate) gate=1; shift ;;   # W-381: the differential gate (header)
        --no-predict) nopred=1; gflag=$1; shift ;;
        --accept-divergence|--input|--files|--native-steps|--steps)
            [ $# -ge 2 ] || usage64 "$1 needs a value"
            gflag=$1
            case $1 in
                --accept-divergence) accept=$2; accept_set=1 ;;
                --input) input=$2 ;;
                --files) files=$2 ;;
                --native-steps) nsteps=$2 ;;
                --steps) isteps=$2 ;;
            esac
            shift 2 ;;
        -*) die "unknown flag $1" ;;
        *) srcs+=("$1"); shift ;;
    esac
done
# ---------------------------------------------------------------- the gate's switches (W-381): every one checked up front, exit 64
case ${T1_BUILD_GATE:-} in ''|0) ;; 1) gate=1 ;; *) usage64 "T1_BUILD_GATE=${T1_BUILD_GATE} (1, 0 or unset)" ;; esac
[ -n "$gate" ] || [ -z "$gflag" ] || usage64 "$gflag needs --gate"
gate_n() { # FLAG VALUE: canonical decimal 1..9223372036854775807, else exit 64
    case $2 in ''|0*|*[!0-9]*) usage64 "$1 $2: not a decimal number 1..9223372036854775807" ;; esac
    if [ ${#2} -gt 19 ] || { [ ${#2} -eq 19 ] && [[ $2 > 9223372036854775807 ]]; }; then
        usage64 "$1 $2: above 9223372036854775807"
    fi
}
if [ -n "$gate" ]; then
    [ -z "$etext" ] || usage64 "--emit-text keeps no image: it has no --gate"
    if [ -n "$accept_set" ]; then
        case $accept in ''|-*) usage64 "--accept-divergence needs a reason (non-empty, not a flag)" ;; esac
    fi
    if [ -n "$input" ]; then
        [ -f "$input" ] && [ -r "$input" ] || usage64 "--input $input: not a readable regular file"
        case $input in /*) ;; *) input=$(cd -P "$(dirname "$input")" && pwd -P)/$(basename "$input") || usage64 "--input $input: cannot resolve it" ;; esac
    fi
    if [ -n "$files" ]; then
        [ -d "$files" ] || usage64 "--files $files: no such directory"
        files=$(cd -P "$files" && pwd -P) || usage64 "--files $files: cannot enter it"
    fi
    nsteps=${nsteps:-400000000000}; gate_n --native-steps "$nsteps"
    isteps=${isteps:-${YANTRA_STEPS:-1000000}}; gate_n --steps "$isteps"
    { [ -z "${T1_GATE_NATIVE:-}" ] && [ -z "${T1_GATE_INTERP:-}" ]; } || [ "${LANDCTL_TEST:-}" = 1 ] \
        || usage64 "T1_GATE_NATIVE / T1_GATE_INTERP: runner override outside test (LANDCTL_TEST=1 only)"
fi
# the compiler: its .t1 sources, one of them the Stage 1 entry module शृङ्खला
compgen -G "$T1_COMPILER_SRC/*.t1" > /dev/null || die "--compiler $T1_COMPILER_SRC holds no .t1 sources"
grep -a -l -m1 '^मण्डलम् शृङ्खला ॥' "$T1_COMPILER_SRC"/*.t1 > /dev/null 2>&1 \
    || die "--compiler $T1_COMPILER_SRC: no source declares मण्डलम् शृङ्खला (the Stage 1 entry module)"
# the spec root: every file the compiler key names as load-bearing (tools/compiler-key-spec.txt `key spec/...`)
while read -r kind path _; do
    [ "$kind" = key ] || continue
    case $path in spec/*) ;; *) continue ;; esac
    case $path in *'*'*|*'?'*|*/) continue ;; esac
    [ -f "$T1_SPEC_ROOT/${path#spec/}" ] || die "--spec-root $T1_SPEC_ROOT has no ${path#spec/} (a file the compiler reads)"
done < <(grep -a -v '^[[:space:]]*#' "$SAS/tools/compiler-key-spec.txt" 2>/dev/null)
spec_default() { [ "$(cd -P "$T1_SPEC_ROOT" && pwd -P)" = "$(cd -P "$SAS/spec" 2>/dev/null && pwd -P)" ]; }
comp_default() { [ "$(cd -P "$T1_COMPILER_SRC" && pwd -P)" = "$(cd -P "$SAS/crates/sadhana-t1/src" 2>/dev/null && pwd -P)" ]; }
# spec_embed_only: non-default spec root differing from $SAS/spec ONLY in files the sarani.t1 embed reads (mkspectables.sh --inputs), with a
# compiler dir whose sarani.t1 is exactly that embed generated from this root. The .t1 sources then carry every changed table, so the seed
# chain builds the right Stage 1 from them. Anything else (another differing file, a sarani.t1 not generated from the root) is false.
spec_embed_only() {
    spec_default && return 1
    [ -f "$T1_COMPILER_SRC/sarani.t1" ] && [ -f "$HERE/t1tests/mkspectables.sh" ] || return 1
    local emb d t rc=0 l f
    emb=$(bash "$HERE/t1tests/mkspectables.sh" --inputs "$SAS") || return 1
    # OS metadata (Finder/AppleDouble/Explorer droppings) is not a spec difference: only real files may differ
    d=$(diff -rq -x .DS_Store -x "._*" -x Thumbs.db "$T1_SPEC_ROOT" "$SAS/spec" 2>/dev/null); [ "$?" -le 1 ] || return 1
    while IFS= read -r l; do
        [ -n "$l" ] || continue
        case $l in "Files "*" differ") f=${l#Files $T1_SPEC_ROOT/}; f=${f%% and *} ;; *) return 1 ;; esac
        printf '%s\n' "$emb" | grep -Fqx -- "$f" || return 1
    done <<< "$d"
    t=$(mktemp "${TMPDIR:-/tmp}/sembed.XXXXXX") || return 1
    bash "$HERE/t1tests/mkspectables.sh" "$T1_SPEC_ROOT" "$t" "$SAS" >/dev/null 2>&1 && cmp -s "$t" "$T1_COMPILER_SRC/sarani.t1" || rc=1
    rm -f -- "$t"; return $rc
}
spec_default || say "spec root $T1_SPEC_ROOT"
comp_default || say "compiler $T1_COMPILER_SRC"
[ -n "$out" ] || [ -n "$etext" ] || die "no -o OUT.elf"
[ -n "$mod" ] && [ -n "$rtn" ] || die "no --entry MODULE ROUTINE"
[ ${#srcs[@]} -gt 0 ] || srcs=(${loads[@]+"${loads[@]}"})
[ ${#srcs[@]} -gt 0 ] || die "no sources (positional or --load)"
for f in "${srcs[@]}"; do [ -r "$f" ] || die "cannot read $f"; done
# R3P1d: the image is a function of the SET of sources, never of their order (W-224, research/22 section 8).
# Stage 1 packs positionally, so the one canonical order is made here: byte order of the path (LC_ALL=C), duplicates dropped.
canon=$(printf '%s\n' "${srcs[@]}" | LC_ALL=C sort -u) || die "cannot order the sources"
srcs=(); while IFS= read -r f; do srcs+=("$f"); done <<< "$canon"

# ---------------------------------------------------------------- the differential gate (W-381): setup, before any build
# is_dev PATH: a device, FIFO or socket (tests follow symlinks) or a path under /dev/: written through, never replaced
is_dev() { case $1 in /dev/*) return 0 ;; esac; [ -c "$1" ] || [ -b "$1" ] || [ -p "$1" ] || [ -S "$1" ]; }
gw=; gdev=; gimg=
if [ -n "$gate" ]; then
    gw=$(mktemp -d "${TMPDIR:-/tmp}/t1-gate.XXXXXX") || cannot "the gate has no temporary directory (TMPDIR=${TMPDIR:-/tmp})"
    trap 'rm -rf "$gw"; [ -n "$gdev" ] || [ -z "$gimg" ] || rm -f -- "$gimg"' EXIT
    if command -v sha256sum >/dev/null 2>&1; then gsum() { sha256sum "$1" | cut -d' ' -f1; }
    elif command -v shasum >/dev/null 2>&1; then gsum() { shasum -a 256 "$1" | cut -d' ' -f1; }
    else cannot "the gate has no sha256 (sha256sum or shasum)"; fi
    if is_dev "$out"; then gdev=1; gimg=$gw/image.elf
    else
        rm -f -- "$out.tmp" "$out.refused" "$out.provenance"   # this script's own sidecars: a stale one never survives
        [ -f "$out" ] && rm -f -- "$out"
        od=$(cd -P "$(dirname "$out")" 2>/dev/null && pwd -P) || die "-o $out: no such directory"
        gimg=$od/$(basename "$out").tmp
    fi
    gnat=${T1_GATE_NATIVE:-}; gint=${T1_GATE_INTERP:-$SAS/tools/t1-interp/yantra-run}
    gstamp() { "$@" --source-stamp 2>&1 | sed -n 's/^source\(-stamp\)\{0,1\}: //p' | head -n 1; }
    ns=; is=; gver=-; gcause=
    if [ -z "$nopred" ]; then
        [ -z "$gnat" ] || [ -x "$gnat" ] || cannot "the native runner $gnat is not executable"
        [ -f "$SAS/tools/t1-run.sh" ] || cannot "no native runner $SAS/tools/t1-run.sh"
        [ -x "$gint" ] || cannot "the interpreter $gint is not executable"
        gver=$("$gint" --version 2>&1 | sed -n 's/^version: //p' | head -n 1); gver=${gver:--}
        is=$(gstamp "$gint")
        case $is in *" missing") cannot "the interpreter has no image ($is)" ;; esac
        # t1-run.sh answers --source-stamp with yantra-run's stamp when one is at hand (H4): the runner the gate runs
        if [ -n "$gnat" ]; then ns=$(gstamp "$gnat")
        else ns=$(SAS_BIN="$(dirname "$gint")" gstamp env -u T1_RUN_REQUIRE_NATIVE bash "$SAS/tools/t1-run.sh"); fi
        if [ -z "$is" ] || [ "$is" = unknown ] || [ -z "$ns" ] || [ "$ns" = unknown ]; then gcause="runner has no source stamp"
        elif [ "$ns" != "$is" ]; then gcause="runner stamp $ns != $is"; fi
    fi
    if [ -n "$is" ] && [ "$ns" = "$is" ]; then gsrc=$is; else gsrc="native=${ns:--} interp=${is:--}"; fi
    if comp_default; then gcst=$(cd "$SAS" && sh tools/src-rev.sh crates/sadhana-t1/src 2>/dev/null) || gcst=-
    else gcst=$(sh "$SAS/tools/src-rev.sh" "$T1_COMPILER_SRC" 2>/dev/null) || gcst=-; fi
    gcst=${gcst:--}
    gtb=$(git -C "$SAS" rev-parse --short=12 HEAD 2>/dev/null) || gtb=
    if [ -z "$gtb" ]; then gtb=-
    elif [ -n "$(git -C "$SAS" status --porcelain --untracked-files=no 2>/dev/null)" ]; then gtb=$gtb-dirty; fi
fi

# One-word rule (TAGSCAN-SPEC section 7): no image leaves this script holding a loader tag word twice.
# rc 77 (the check could not run) is not a pass but not a build failure either; rc 1 refuses the image.
tag_words() {
    local f=${1:-$out} log=${2:-$out.tagwords.log}   # W-381: the gated build checks $out.tmp, its log in the gate dir
    sh "$ROOT/tools/check-tag-words.sh" "$f" > "$log" 2>&1
    case $? in 0) rm -f "$log" ;; 77) say "tag-words check could not run (exit 77)" ;;
        *) cat "$log" >&2; die "one-word rule: $f holds a tag word more than once — refused" ;; esac
}

# ---------------------------------------------------------------- the t1_image route
via_t1_image() {
    [ -z "$gate" ] || cannot "the gate has no t1_image route (it needs Stage 1: the image it runs is the one Stage 1 cut)"
    say "route t1_image ($BIN/t1_image)"
    [ -x "$BIN/t1_image" ] || die "no t1_image at $BIN"
    local args=(--spec-root "$T1_SPEC_ROOT" --compiler "$T1_COMPILER_SRC")
    for f in ${loads[@]+"${loads[@]}"}; do args+=(--load "$f"); done
    rm -f "$out"
    "$BIN/t1_image" "${args[@]}" --entry "$mod" "$rtn" -o "$out" "${srcs[@]}" > "$out.build.log" 2>&1
    local rc=$?
    [ "$rc" -eq 0 ] && [ -s "$out" ] || { tail -20 "$out.build.log" >&2; die "t1_image exited $rc (log $out.build.log)"; }
    tag_words
    say "wrote $out ($(wc -c < "$out" | tr -d ' ') octets) by t1_image"
    exit 0
}
[ -n "$etext" ] && [ "${T1_BUILD_ROUTE:-}" = t1_image ] && die "--emit-text has no t1_image route"
[ "${T1_BUILD_ROUTE:-}" = t1_image ] && via_t1_image

# ---------------------------------------------------------------- Stage 1, keyed by its sources
# one compiler_key compute per build (and none when psx-rerun pinned it): the callee calls it ~6 times, ~2 s each
_cp=${T1_CKEY_PIN:-}
case $_cp in "${_cp%%|*}|${T1_COMPILER_SRC:-}|${T1_SPEC_ROOT:-}") ;; *) _ck=$(compiler_key_compute) && [ -n "$_ck" ] && export T1_CKEY_PIN="$_ck|${T1_COMPILER_SRC:-}|${T1_SPEC_ROOT:-}" ;; esac
stage1() {
    S1DIR=$CACHE/stage1/$(compiler_key)
    S1=$S1DIR/stage1.elf
    stage1_ok "$S1" && return 0       # sealed AND, when the record names this key's image, that image (8f F1)
    local n=
    # the seed chain bakes in the seed's own spec tables: it makes a Stage 1 only for the default spec root or one differing in sarani.t1 embed tables alone (spec_embed_only)
    if spec_default || spec_embed_only; then n=$(stage1_native_path) || n=; else say "a non-default --spec-root: no native Stage 1 from the seed chain"; fi
    if [ -n "$n" ] && stage1_ok "$n"; then S1=$n; return 0; fi
    switch T1_BUILD_CACHED_ONLY && cannot "no cached Stage 1 for this compiler ($S1)"
    if [ -n "$n" ] && stage1_native "$n"; then   # from a trusted earlier image, natively, in seconds (t1-native-lib.sh)
        stage1_ok "$n" || die "the natively made Stage 1 $n is not the image tools/compiler-image.sha256 records for this key"
        S1=$n; return 0
    fi
    switch T1_BUILD_COLD || { say "no cached Stage 1 and no trusted earlier image to make it from natively (T1_STAGE1_SEED, the image tools/compiler-image.sha256 records, a pinned ancestor); T1_BUILD_COLD=1 builds it with t1_image (25-70 min)"; return 1; }
    [ -x "$BIN/t1_image" ] || { say "no cached Stage 1 and no t1_image to build one (seed the cache: see t1-native-lib.sh)"; return 1; }
    say "building Stage 1 once for this compiler (t1_image, 25-70 min) -> $S1"
    mkdir -p "$S1DIR" || return 1
    rm -f "$S1" "$S1.sha256"          # an entry stage1_ok refused is not to be kept
    local tmp; tmp=$(tmpname "$S1")   # one temp per process: concurrent cold builds never share a file
    # the default compiler keeps its historical repo-relative spelling (names enter nothing, but the log stays as it was)
    local c=crates/sadhana-t1/src; comp_default || c=$T1_COMPILER_SRC
    ( cd "$SAS" && "$BIN/t1_image" --spec-root "$T1_SPEC_ROOT" --compiler "$c" \
        --entry शृङ्खला स्वपरीक्षास्वप्रतिबिम्बम् -o "$tmp" "$c"/*.t1 ) > "$S1DIR/stage1.log.$$" 2>&1
    if [ -s "$tmp" ]; then rm -f "$S1DIR/stage1.log.$$"; publish "$tmp" "$S1" && { stage1_ok "$S1" || die "the t1_image Stage 1 is not the image tools/compiler-image.sha256 records for this key"; }
    else mv -f "$S1DIR/stage1.log.$$" "$S1DIR/stage1.log"; rm -f "$tmp"; say "Stage 1 build failed; see $S1DIR/stage1.log"; return 1; fi
}

# ---------------------------------------------------------------- the host's native Stage 1
native() {
    read -r NATIVE_TGT _ <<< "$(host_target)"
    [ -n "$NATIVE_TGT" ] || return 1
    NATIVE=$(translate "$S1" stage1.elf) && return 0
    switch T1_BUILD_CACHED_ONLY && cannot "no cached $NATIVE_TGT translation of Stage 1"
    return 1
}

route=${T1_BUILD_ROUTE:-auto}
case $route in auto|native|yantra) ;; *) die "T1_BUILD_ROUTE=$route (native | yantra | t1_image)" ;; esac
if ! stage1; then
    [ -z "$etext" ] || die "--emit-text needs a Stage 1 (no t1_image route)"
    [ "$route" = auto ] || die "route $route needs Stage 1, which could not be had"
    switch T1_BUILD_COLD || cannot "no Stage 1 could be had, and the t1_image route is a cold build: T1_BUILD_COLD=1 allows it (or T1_BUILD_ROUTE=t1_image)"
    say "no Stage 1 could be had; falling back"
    via_t1_image
fi
if [ "$route" != yantra ]; then
    if native; then route=native
    elif [ "$route" = native ]; then die "route native: no native Stage 1 for this host"
    else route=yantra; fi
fi
if [ "$route" = yantra ] && ! [ -x "$BIN/yantra-run" ]; then
    [ -z "$etext" ] || die "--emit-text: no yantra-run at $BIN"
    [ "${T1_BUILD_ROUTE:-auto}" = auto ] || die "route yantra: no yantra-run at $BIN"
    die "the native translation of Stage 1 failed (see the t1-native: lines above: e.g. SEEDPIN STALE, or a publish refusal) and there is no yantra-run at $BIN; the t1_image route is RETIRED and is not a fallback"
fi

# ---------------------------------------------------------------- pack, run, cut out the ELF
work=$(mktemp -d "${TMPDIR:-/tmp}/t1-build.XXXXXX") || die "no temporary directory"
trap 'rm -rf "$work"; [ -z "$gw" ] || rm -rf "$gw"; [ -n "$gdev" ] || [ -z "$gimg" ] || rm -f -- "$gimg"' EXIT
sh "$ROOT/tools/pack-corpus.sh" "$work/input.blob" "${srcs[@]}" > "$work/pack.log" || die "packing failed"
if [ "$route" = native ]; then
    say "route native ($NATIVE_TGT: $NATIVE; Stage 1 $S1)"
    env -u YANTRA_INPUT_NAME ${etext:+YANTRA_INPUT_TRACE=2} YANTRA_INPUT="$work/input.blob" YANTRA_INPUT_ENTRY="$mod $rtn" \
        YANTRA_RAM=2684354560 YANTRA_STEPS=10000000000000 "$NATIVE" > "$work/sink" 2> "$work/log"
else
    say "route yantra ($BIN/yantra-run $S1)"
    env -u YANTRA_INPUT_NAME ${etext:+YANTRA_INPUT_TRACE=2} YANTRA_INPUT="$work/input.blob" YANTRA_INPUT_ENTRY="$mod $rtn" \
        YANTRA_RAM=2684354560 YANTRA_STEPS=200000000000 "$BIN/yantra-run" "$S1" > "$work/sink" 2> "$work/log"
fi
status=$(sed -n 's/.*status: Some(\([0-9][0-9]*\)).*/\1/p' "$work/log" | tail -1)
if [ -n "$etext" ]; then cp "$work/sink" "$etext" || die "cannot write $etext"; echo "${status:-NONE}" > "$etext.status"; cp "$work/log" "$etext.log" 2>/dev/null; say "wrote raw sink $etext ($(wc -c < "$etext" | tr -d " ") octets), trace level 2, Stage 1 status ${status:-NONE}"; exit 0; fi
if [ "${status:-}" != 1200 ]; then
    tail -20 "$work/log" >&2
    relay_refusal "$work/sink" "${status:-}" >&2
    die "Stage 1 halted with status ${status:-NONE}, not 1200 (BUILT) — no image written"
fi
elf_off() { # SINK: byte offset of the first "\177ELF", found in bounded windows (never one unbounded grep line); empty when none
    local m o win=1048576 n
    m=$(printf '\177ELF')
    n=$(wc -c < "$1" | tr -d ' ')
    while :; do
        o=$(LC_ALL=C grep -abo -m1 "$m" "$1" 2>/dev/null | cut -d: -f1 | head -n 1)   # K2b: no head|grep pipe (EPIPE/SIGPIPE under load)
        [ -n "$o" ] && { echo "$o"; return 0; }
        [ "$win" -ge "$n" ] && return 1
        win=$((win * 8))
    done
}
cut_elf() { # SINK OUT: copy SINK from its first "\177ELF" to the byte before the last; rc 1 when no ELF
    local off len
    off=$(elf_off "$1")
    [ -n "$off" ] || return 1
    len=$(wc -c < "$1" | tr -d ' ')
    # RXC-SINK: head first, tail (the reader of everything) last - never `tail | head -c`: head exits after its count, the
    # trailing marker octet is then written to a closed pipe, tail dies of SIGPIPE and `set -o pipefail` makes rc 141 (read as "no ELF" under load)
    head -c $((len - 1)) "$1" | tail -c +$((off + 1)) > "$2"
}
[ -n "$gate" ] || {
cut_elf "$work/sink" "$out" || {
    # K2b: say WHAT the sink holds (no retry loop): head octets in hex, the sink kept for the post-mortem
    kept=${TMPDIR:-/tmp}/t1-build-nosink.$$; cp "$work/sink" "$kept" 2>/dev/null
    die "the sink holds no ELF (sink $(wc -c < "$work/sink" | tr -d ' ') octets, status ${status:-NONE}, head $(od -An -tx1 -N16 "$work/sink" | tr -s ' \n' ' '), kept $kept, log tail: $(tail -n 3 "$work/log" | tr '\n' '|'))"
}
chmod +x "$out"
tag_words
say "wrote $out ($(wc -c < "$out" | tr -d ' ') octets) by Stage 1, route $route"
exit 0
}

# ---------------------------------------------------------------- the differential gate (W-381): runs, figures, verdict
cut_elf "$work/sink" "$gimg" || {
    kept=${TMPDIR:-/tmp}/t1-build-nosink.$$; cp "$work/sink" "$kept" 2>/dev/null
    die "the sink holds no ELF (sink $(wc -c < "$work/sink" | tr -d ' ') octets, status ${status:-NONE}, head $(od -An -tx1 -N16 "$work/sink" | tr -s ' \n' ' '), kept $kept, log tail: $(tail -n 3 "$work/log" | tr '\n' '|'))"
}
chmod +x "$gimg"
tag_words "$gimg" "$gw/tagwords.log"
gish=$(gsum "$gimg"); gsz=$(wc -c < "$gimg" | tr -d ' ')
gate_run() { # TAG STEPS CMD...: one engine on the image in $gw; caller's YANTRA_* unset, YANTRA_INPUT only from --input
    local tag=$1 steps=$2; shift 2
    ( cd "$gw" || exit 77
      for v in $(env | sed -n 's/^\(YANTRA_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
      unset T1_RUN_REQUIRE_NATIVE T1_BUILD_CACHED_ONLY T1_BUILD_COLD
      [ -z "$input" ] || export YANTRA_INPUT="$input"
      export YANTRA_STEPS="$steps"
      "$@" ) <"${input:-/dev/null}" >"$gw/$tag.out" 2>"$gw/$tag.err"
}
gate_mod48() { # DECIMAL: the value cut to 48 bits (digit by digit: no 64-bit shell math, every partial below 2^53)
    printf '%s\n' "$1" | awk '{ r = 0; for (i = 1; i <= length($0); i++) r = (r * 10 + substr($0, i, 1)) % 281474976710656; printf "%.0f\n", r }'
}
gate_figure() { # TAG RC: the one-line figure of a run (section 1.2.6)
    local tag=$1 rc=$2 hl s tl
    tl="$(wc -c < "$gw/$tag.out" | tr -d ' ') octet(s) printed, sha256 $(gsum "$gw/$tag.out")"
    hl=$(sed -n 's/^halt: //p' "$gw/$tag.err" | head -n 1)
    [ "$rc" = 75 ] && { echo "paused at a WAIT; $tl"; return; }
    case $rc:$hl in
        [01]:"Finisher {"*)
            s=$(printf '%s' "$hl" | sed -n 's/.*status: Some(\([0-9][0-9]*\)).*/\1/p')
            [ -n "$s" ] || s=$(printf '%s' "$hl" | sed -n 's/^Finisher { value: \([0-9][0-9]*\).*/\1/p')
            if [ -n "$s" ]; then echo "finished, status $(gate_mod48 "$s"); $tl"; else echo "inconclusive: rc $rc; $tl"; fi ;;
        [013]:StepLimit*|[013]:*[Ss]tep*[Ll]imit*|[013]:*[Bb]udget*) echo "inconclusive: rc $rc; $tl" ;;
        [013]:Wait*) echo "paused at a WAIT; $tl" ;;
        [013]:?*) echo "refused: $hl; $tl" ;;
        3:) echo "refused: $(head -n 1 "$gw/$tag.err"); $tl" ;;
        *) echo "inconclusive: rc $rc; $tl" ;;
    esac
}
gate_agree() { # sets gcause; rc 0 iff the two figures agree (section 1.2.7)
    gcause=
    case $gfn in finished,*|refused:*) ;; *) gcause="inconclusive (native: $gfn | interp: $gfi)"; return 1 ;; esac
    case $gfi in finished,*|refused:*) ;; *) gcause="inconclusive (native: $gfn | interp: $gfi)"; return 1 ;; esac
    if [ "${gfn%%; *}" != "${gfi%%; *}" ]; then
        case $gfn/$gfi in finished,*/finished,*) gcause="status differs" ;; *) gcause="figures differ" ;; esac
        return 1
    fi
    cmp -s "$gw/n.out" "$gw/i.out" || { gcause="stdout differs"; return 1; }
    return 0
}
gate_prov() { # FINAL-PATH: the record, keys in the order of section 2
    local f
    echo "verdict: $gv"
    echo "reason: ${accept:--}"
    [ -z "$gcause" ] || echo "cause: $gcause"
    echo "entry: $mod $rtn"
    echo "t1_build: $gtb"
    echo "compiler_stamp: $gcst"
    echo "source_stamp: $gsrc"
    echo "route: $route"
    echo "native_steps: $nsteps"
    echo "interp_steps: $isteps"
    echo "interp: $gver"
    echo "image_sha256: $gish  $1"
    for f in "${srcs[@]}"; do echo "source_sha256: $(gsum "$f")  $f"; done
    [ -z "$input" ] || echo "input_sha256: $(gsum "$input")  $input"
    echo "native: $gfn"
    echo "interp_run: $gfi"
}
gfn=-; gfi=-; gagree=
if [ -n "$nopred" ]; then gcause="unchecked: --no-predict ran neither engine"
elif [ -z "$gcause" ]; then
    if [ -n "$gnat" ]; then gate_run n "$nsteps" "$gnat" ${files:+--files "$files"} "$gimg"
    else gate_run n "$nsteps" env T1_RUN_REQUIRE_NATIVE=1 bash "$SAS/tools/t1-run.sh" ${files:+--files "$files"} "$gimg"; fi
    nrc=$?
    gate_run i "$isteps" "$gint" ${files:+--files "$files"} "$gimg"; irc=$?
    [ "$nrc" != 77 ] || cannot "the native engine could not run (rc 77): $(head -n 1 "$gw/n.err")"
    [ "$irc" != 77 ] || cannot "the interpreter could not run (rc 77): $(head -n 1 "$gw/i.err")"
    if [ "$nrc" = 3 ] && grep -a -q 'no native target' "$gw/n.err"; then cannot "no native target on this host: $(grep -a -m1 'no native target' "$gw/n.err")"; fi
    gfn=$(gate_figure n "$nrc"); gfi=$(gate_figure i "$irc")
    gate_agree && gagree=1
fi
if [ -n "$gagree" ]; then gv=AGREED
elif [ -n "$accept_set" ]; then if [ -n "$nopred" ]; then gv=UNCHECKED; else gv=ACCEPTED; fi
else gv=REFUSED; fi
if [ "$gv" = AGREED ]; then say "gate:     $gv — $gfn"; else say "gate:     $gv — native: $gfn | interp: $gfi"; fi
if [ "$gv" = REFUSED ]; then
    if [ -n "$gdev" ]; then
        gate_prov - | sed 's/^/t1-build: prov:     /' >&2
        say "STOPPED AT the differential gate (W-381): $gcause. The image is withheld from device $out and NOT written. Pass --accept-divergence <reason> to write it anyway."
        exit 97
    fi
    mv -f -- "$gimg" "$out.refused" || die "cannot move the refused image to $out.refused"
    chmod -x "$out.refused"
    gate_prov "$out.refused" > "$out.provenance.tmp" && mv -f -- "$out.provenance.tmp" "$out.provenance" || die "cannot write $out.provenance"
    say "prov:     $gv -> $out.provenance"
    say "STOPPED AT the differential gate (W-381): $gcause. The image is at $out.refused and NOT at $out. Pass --accept-divergence <reason> to write it anyway."
    exit 97
fi
if [ -n "$gdev" ]; then
    cat "$gimg" > "$out" || die "cannot write the image through to $out"
    gate_prov "$out" | sed 's/^/t1-build: prov:     /' >&2
else
    mv -f -- "$gimg" "$out" || die "cannot move the image to $out"
    gate_prov "$out" > "$out.provenance.tmp" && mv -f -- "$out.provenance.tmp" "$out.provenance" || die "cannot write $out.provenance"
    say "prov:     $gv -> $out.provenance"
fi
say "wrote $out ($gsz octets) by Stage 1, route $route gate $gv"
