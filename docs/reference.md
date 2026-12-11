> This is the full technical reference that used to be the README. Start at the [README](../README.md) for the overview.

<p align="center">
  <img src="../assets/banner.png" alt="संस्कृतयन्त्रम् · Sassembly — a grammar-based instruction set. Stage 2 == Stage 1, byte for byte." width="100%">
</p>

<p align="center">
  <a href="#status-and-stability"><img src="https://img.shields.io/badge/version-v1.2.1-A63A21?style=flat-square&labelColor=2B2521" alt="version v1.2.1"></a>
  <a href="#licence"><img src="https://img.shields.io/badge/licence-AGPL--3.0-A63A21?style=flat-square&labelColor=2B2521" alt="licence AGPL-3.0-only"></a>
  <a href="#the-claim-and-how-to-check-it"><img src="https://img.shields.io/badge/target-RISC--V%20RV64-1F6F6B?style=flat-square&labelColor=2B2521" alt="target RISC-V RV64"></a>
  <a href="https://paramtatv.github.io/sassembly/"><img src="https://img.shields.io/badge/docs-paramtatv.github.io%2Fsassembly-1F6F6B?style=flat-square&labelColor=2B2521" alt="documentation"></a>
</p>

<p align="center">
  <a href="https://discord.gg/XvYvXR8HAh"><img src="../assets/btn-discord.png" alt="Join the study group on Discord · अध्ययनसङ्घः" width="344"></a>
</p>

<h1 align="center">Sassembly · संस्कृतयन्त्रम्</h1>

<p align="center">
  <strong>A compiler that compiles itself, written in a language with no English in it,<br>
  targeting bare-metal RISC-V.</strong>
</p>

<p align="center">
  <a href="https://paramtatv.github.io/sassembly/">docs and playground</a> ·
  <a href="https://discord.gg/XvYvXR8HAh">study group</a> ·
  <a href="../CHANGELOG.md">changelog</a> ·
  <a href="../ANNOUNCEMENT-v1.0.2.md">v1.0.2 announcement</a> ·
  <a href="../ANNOUNCEMENT-v1.0.1.md">v1.0.1 announcement</a> ·
  <a href="../ANNOUNCEMENT-v1.0.0.md">v1.0.0 announcement</a> ·
  <a href="../ANNOUNCEMENT-v0.4.0.md">v0.4.0 announcement</a> ·
  <a href="../ANNOUNCEMENT-v0.2.0.md">v0.2.0 announcement</a>
</p>

---

Sassembly is an instruction set architecture and a systems language whose
keywords are Sanskrit words and whose operand roles are marked by **kāraka
sigils** rather than by position or punctuation. Its compiler is written in
Sassembly. That compiler, compiled by itself, produces a byte-identical copy of
itself.

## Why Sassembly?

Sassembly is an **AI-native programming language**. The aim is a language that
can evolve cyberspace rapidly, and give it a **safe and efficient programming
layer that is usable by everyone**. Fast build, run and execute are part of
that, but they are not the point.

* **AI-native.** A language that people and models both write has to leave no
  room for guessing. Every operand carries its role in a kāraka sigil, so a
  statement reads the same to a person and to the parser, and a malformed one is
  malformed for the same reason in both. Every instruction has a name; there is
  no escape hatch to a raw encoding. A model that writes Sassembly is told, by
  name, what it got wrong (see [spec/diagnostics.tsv](../spec/diagnostics.tsv)).
* **Safe.** A bad access halts with a named refusal, not an opaque fault:
  out-of-bounds read `0x355`, aliasing `0x35b`, overflow `0x35c`, out-of-bounds
  write `0x35d`. Arena handles are checked for generation and object bounds.
  File access needs an explicit grant, and `..`, absolute paths and symlinks
  leaving it are refused. A run that waits on the clock is recorded in an event
  log and can be replayed exactly. The build interprets your program, compares
  it with the native run, and refuses the image if they disagree.
* **Efficient.** The compiler is written in Sassembly, targets bare-metal
  RISC-V RV64 with no LLVM and no external toolchain, and reproduces itself
  byte for byte (Stage 2 == Stage 1). Native packages for three targets build
  and run `.t1` programs with no Rust and no emulator, needing only POSIX `sh`,
  `awk`, `od`, `grep` and `sha256sum` or `shasum`.
* **For everyone.** The source has no English in it, and it runs in a browser
  [playground](https://paramtatv.github.io/sassembly/playground.html) with no
  server and nothing to install. The licence is AGPL-3.0-only, with a
  commercial licence available.

Sassembly is a systems language on the same footing as C and Rust: it compiles
to RISC-V and runs natively. What it does today, and what it cannot, is stated
in [What this cannot do](#what-this-cannot-do) and [LIMITS.md](../LIMITS.md).

> [!IMPORTANT]
> This release completes the language and its self-hosting compiler. It is still
> a **research artifact**, not an application toolchain — see
> [What this cannot do](#what-this-cannot-do), which is deliberately placed
> before the tutorial.

> **v1.2.** Sassembly v1.2 runs programs natively on x86_64 and aarch64 Linux and macOS; Windows is not yet supported. Native runs match the reference interpreter on halts, exit codes, step ceiling and infinite-loop detection. Atomics, vectors, threads, event replay, SMP and most CSR/SBI calls have no native route in v1.2.1; floating point (F and D) is native. No interpreter is shipped, so `tools/t1-run.sh` refuses such a run (exit 1) instead of rerunning it. Entropy and an outbound TCP client are not available. The default guest memory is 20 MiB; the compiler works in a 512 MiB record region. The wasm32 target supports the integer subset only. See [LIMITS.md](../LIMITS.md). The install and measurement sections below are as measured for v1.1.0 and were not re-measured for v1.2.

## General Availability

Sassembly v1.2.1 is generally available. The release is attached to the [v1.2.1 release](https://github.com/paramtatv/sassembly/releases/tag/v1.2.1-1) with a `SHA256SUMS-v1.2.1`.

What General Availability covers:

* **Native packages for three targets:** x86-64 Linux, macOS arm64 (Apple silicon) and macOS x86-64 (Intel). Each compiles and runs `.t1` programs with no Rust and no emulator. There is no Linux aarch64 package and no Windows build in v1.2.1.
* **A self-hosting compiler:** the v1.2 Stage 1 image is 1,146,370 octets, and Stage 2 equals Stage 1, byte-identical.
* **Stated limits:** 44 of 49 probes on aarch64-macos agree with the reference interpreter in exit code and stdout; the other 5 differ in exit code only. See [LIMITS.md](../LIMITS.md).

Install: pick a package in [Install](#install), check it against `SHA256SUMS-v1.2.1`, unpack it and run `bin/sassembly-build` and `bin/sassembly-run`. A first program (saved as `शृङ्खला.t1`; the output is as shown in [section 1](#1-the-smallest-program-in-t1) below):

```
मण्डलम् शृङ्खला ॥
आयातः अष्टक ।

॰ Prints a message one octet at a time, then returns 0.  The routine's name is fixed by stage1.elf.
सार्वजनिक वृत्तिः स्वपरीक्षास्वप्रतिबिम्बम् ददाति न६४ आदि
    चरः सन्देश ॱॱ अङ्कः अन्तः अ८ भवति उक्तम् नमस्ते संसार इति ।
    चरः क्रमः ॱॱ न६४ भवति ० ।
    यावत् क्रमः न्यूनम् सन्देश ॱ दैर्घ्य आदि
        चरः ग ॱॱ न६४ भवति अष्टकॱमुद्रणम् सन्देश अङ्कः क्रमः अन्तः ।
        क्रमः भवति क्रमः योगः १ ।
    इति
    चरः घ ॱॱ न६४ भवति अष्टकॱमुद्रणम् १० ।
    प्रत्यागमनम् ० ।
इति
```

Licence: AGPL-3.0-only ([LICENSE](../LICENSE)); a commercial licence is available, see [COMMERCIAL-LICENSE.md](../COMMERCIAL-LICENSE.md).

---

## Install

Sassembly v1.2 is pure Sassembly: there is no Rust in the tree and none is needed to build or run a program.

### Native packages (v1.2): no Rust, no emulator

Each package compiles and runs `.t1` programs natively. It holds the v1.2 Stage 1 compiler and the RV64-to-native translator, both translated ahead of time for the target, plus `bin/sassembly-build`, `bin/sassembly-run`, an example and a `SHA256SUMS` for every file. It needs only POSIX `sh`, `awk`, `od`, `grep` and `sha256sum` or `shasum`. The packages are attached to the [v1.2.1 release](https://github.com/paramtatv/sassembly/releases/tag/v1.2.1-1).

| OS | archive | sha256 |
|---|---|---|
| Linux x86-64 | `sassembly-native-v1.2.1-x86_64-linux.tar.gz` | `d427aec117b4ae7a41bc3837e92c079669d3f8cc4b515eccd6466d073239194a` |
| Linux aarch64 | `sassembly-native-v1.2.1-aarch64-linux.tar.gz` | not shipped in v1.2.1 |
| macOS arm64 (Apple silicon) | `sassembly-native-v1.2.1-aarch64-macos.tar.gz` | `4710cc63a09265a5cf1c77e755e03b8cee08dc38f4d5df7a2034f021c9bc10ee` |
| macOS x86-64 (Intel) | `sassembly-native-v1.2.1-x86_64-macos.tar.gz` | `5b1ea2e9af589c6b17204894831b5b23e74cc2c1269f83862afdffcdff9143ca` |

The sha256s are those in the release's `SHA256SUMS-v1.2.1`. There is no Windows build. There is no Linux aarch64 package in v1.2.1.

```sh
V=v1.2.1; T=sassembly-native-$V-TARGET.tar.gz       # TARGET: x86_64-linux, aarch64-linux, aarch64-macos, x86_64-macos
gh release download $V -R paramtatv/sassembly -p "$T" -p SHA256SUMS-$V
grep " $T\$" SHA256SUMS-$V | sha256sum -c -          # macOS: ... | shasum -a 256 -c -
tar xzf $T && cd sassembly-native-$V-TARGET
bin/sassembly-build -o n.elf example/namaste.t1 && bin/sassembly-run n.elf
# macOS only, if Gatekeeper blocks the files (downloaded via a browser):
xattr -dr com.apple.quarantine .
```

### From a checkout

```sh
git clone https://github.com/paramtatv/sassembly && cd sassembly
tools/t1-build.sh --entry MODULE ROUTINE -o out.elf prog.t1
tools/t1-run.sh out.elf
```

`bin/sassembly-run` and `tools/t1-run.sh` run an image through the native translation. Features with no native route (atomics, threads, event replay, SMP, vectors) are refused without a `yantra-run`; they are listed in [LIMITS.md](../LIMITS.md), with the five known exit-code-only differences; v1.2.1 needs no Python.

Assembling T0 `.sas` text uses the v1.0.2 `sadhana` binary from the [v1.0.2 release](https://github.com/paramtatv/sassembly/releases/tag/v1.0.2); it is not rebuilt in this tree.

---


## Write your first program in Sanskrit

Sassembly has two layers. **`.sas`** is the assembler form (T0): one instruction per line, operands marked by kāraka sigils. **`.t1`** is the systems language (T1): routines, loops, arrays, modules. The outputs shown are real.

Two facts first.

* **A `.t1` is compiled by the self-hosted Stage 1 compiler**, run natively by `tools/t1-build.sh` (or `bin/sassembly-build` in a native package). The compiler takes its entry from the command line: `--entry MODULE ROUTINE`. The examples below name it explicitly.
* **Exit codes.** `tools/t1-run.sh` and `bin/sassembly-run` exit 0 when the program's halt status is 0 and 1 otherwise. That is a report, not a tool failure.

### 0. Get the tools

Either download a native package for your machine (see [Install](#install)), or clone the repository and use `tools/t1-build.sh` and `tools/t1-run.sh`. Both need only POSIX `sh`, `awk`, `od`, `grep`, `sha256sum` or `shasum`. The RV64-to-native translator is `tools/anuvada` over a native image. No Python or Rust is needed.


### 1. The smallest program, in `.t1`

Save as `शृङ्खला.t1`. It prints a message one octet at a time and returns 0.

```
मण्डलम् शृङ्खला ॥
आयातः अष्टक ।

॰ Prints a message one octet at a time, then returns 0.  The routine's name is fixed by stage1.elf.
सार्वजनिक वृत्तिः स्वपरीक्षास्वप्रतिबिम्बम् ददाति न६४ आदि
    चरः सन्देश ॱॱ अङ्कः अन्तः अ८ भवति उक्तम् नमस्ते संसार इति ।
    चरः क्रमः ॱॱ न६४ भवति ० ।
    यावत् क्रमः न्यूनम् सन्देश ॱ दैर्घ्य आदि
        चरः ग ॱॱ न६४ भवति अष्टकॱमुद्रणम् सन्देश अङ्कः क्रमः अन्तः ।
        क्रमः भवति क्रमः योगः १ ।
    इति
    चरः घ ॱॱ न६४ भवति अष्टकॱमुद्रणम् १० ।
    प्रत्यागमनम् ० ।
इति
```

Compile and run natively from a checkout (or with the native package: `bin/sassembly-build` and `bin/sassembly-run`):

```console
$ tools/t1-build.sh --entry शृङ्खला स्वपरीक्षास्वप्रतिबिम्बम् -o prog.elf शृङ्खला.t1
$ tools/t1-run.sh prog.elf
नमस्ते संसार
[exit status 0]
```


### 2. A loop and an array, in `.t1`

Save as `शृङ्खला.t1` (a new directory). It puts the squares of 1 to 8 into a growing array, then walks the array, printing and summing.

```
मण्डलम् शृङ्खला ॥
आयातः अष्टक ।

॰ Prints a number in decimal: the leading digits first (recursion), then the last one.
वृत्तिः अङ्कमुद्रणम् आदाय मान ॱॱ न६४ ददाति न६४ आदि
    यदि मान अधिकम् ९ आदि
        चरः अग्रिम ॱॱ न६४ भवति मान विभाजनम् १० ।
        चरः क ॱॱ न६४ भवति अङ्कमुद्रणम् अग्रिम ।
    इति
    चरः अन्तिम ॱॱ न६४ भवति मान शेषः १० ।
    चरः कोड ॱॱ न६४ भवति ४८ योगः अन्तिम ।
    चरः ख ॱॱ न६४ भवति अष्टकॱमुद्रणम् कोड ।
    प्रत्यागमनम् ० ।
इति

॰ Squares of 1..8 go into a growing array; then the array is walked and summed.
सार्वजनिक वृत्तिः स्वपरीक्षास्वप्रतिबिम्बम् ददाति न६४ आदि
    चरः सूची ॱॱ अङ्कः अन्तः न६४ भवति ० ।
    चरः क्रमः ॱॱ न६४ भवति १ ।
    यावत् क्रमः न्यूनम् ९ आदि
        चरः वर्ग ॱॱ न६४ भवति क्रमः गुणनम् क्रमः ।
        सूची अङ्कः सूची ॱ दैर्घ्य अन्तः भवति वर्ग ।
        क्रमः भवति क्रमः योगः १ ।
    इति
    चरः सञ्चयः ॱॱ न६४ भवति ० ।
    चरः सूचक ॱॱ न६४ भवति ० ।
    यावत् सूचक न्यूनम् सूची ॱ दैर्घ्य आदि
        चरः मान ॱॱ न६४ भवति सूची अङ्कः सूचक अन्तः ।
        चरः ख ॱॱ न६४ भवति अङ्कमुद्रणम् मान ।
        चरः विराम ॱॱ न६४ भवति अष्टकॱमुद्रणम् ३२ ।
        सञ्चयः भवति सञ्चयः योगः मान ।
        सूचक भवति सूचक योगः १ ।
    इति
    चरः ग ॱॱ न६४ भवति अष्टकॱमुद्रणम् ६१ ।
    चरः घ ॱॱ न६४ भवति अष्टकॱमुद्रणम् ३२ ।
    चरः ङ ॱॱ न६४ भवति अङ्कमुद्रणम् सञ्चयः ।
    चरः च ॱॱ न६४ भवति अष्टकॱमुद्रणम् १० ।
    प्रत्यागमनम् ० ।
इति
```

```console
$ tools/t1-build.sh --entry शृङ्खला स्वपरीक्षास्वप्रतिबिम्बम् -o prog.elf शृङ्खला.t1
$ tools/t1-run.sh prog.elf
1 4 9 16 25 36 49 64 = 204
[exit status 0]
```

### 3. The same idea in `.sas`

`.sas` is assembled by the v1.0.2 `sadhana` binary (the assembler is not rebuilt in this pure-Sassembly tree), no compiler image needed. Save as `namaste.sas` (it is `spec/namaste.sas` in the repository). It loops over a string of octets and writes each to the console.

```
॰ नमस्ते — पहला देवनागरी कार्यक्रम जो धातु पर बोलता है
॰
॰ सन्देश दत्त-कोष्ठक में है; यह उसे एक-एक अष्टक करके UART को लिखता है।
॰ QEMU virt का UART ०x10000000 पर, समापक ०x100000 पर।

॰ UART का पता
उपरिभारः क्षणिक०म् ०षोड्१००००न ।

॰ सन्देश का पता, स्थान-सापेक्ष
स्थानसापेक्षयोगः क्षणिक१म् सन्देशःॱउपरिन ।
योगः क्षणिक१म् क्षणिक१न सन्देशःॱअधःन ।

मुद्रणम्ॱॱ
आहारःॱअ८ क्षणिक२म् क्षणिक१त् ०न ।
समलङ्घनम् क्षणिक२न शून्यःत् समाप्तिःय् ।
निधानम्ॱअ८ क्षणिक०य् ०न क्षणिक२न ।
योगः क्षणिक१म् क्षणिक१न १न ।
लङ्घनम् शून्यःम् मुद्रणम्य् ।

समाप्तिःॱॱ
॰ समापक को ०x5555 — निकास ०
उपरिभारः क्षणिक४म् ०षोड्१००न ।
उपरिभारः क्षणिक५म् ०षोड्५न ।
योगः क्षणिक५म् क्षणिक५न ०षोड्५५५न ।
निधानम्ॱअ३२ क्षणिक४य् ०न क्षणिक५न ।

चक्रःॱॱ
लङ्घनम् शून्यःम् चक्रःय् ।

॥ कोष्ठकम् ॱदत्त ॥
सन्देशःॱॱ
॥ अष्टकाः उक्तम् नमस्ते संसार इति ॥
॥ अष्टकाः १० ० ॥
```

```console
$ ./sadhana namaste.sas namaste.elf
namaste.elf: 1 file(s) assembled, entry 0x80000000
$ ./yantra-run namaste.elf
नमस्ते संसार
halt: Finisher { value: 21845, status: Some(0) }
steps: 184 executed instructions
```

### 4. Name your own entry

`tools/t1-build.sh` compiles `.t1` sources natively and lets you name the entry. Save this as `नमस्कारः.t1`:


```
मण्डलम् नमस्कारः ॥
आयातः अष्टक ।

॰ Prints a message one octet at a time, then returns 0.  Here the entry is the one you name with --entry.
सार्वजनिक वृत्तिः मुख्यम् ददाति न६४ आदि
    चरः सन्देश ॱॱ अङ्कः अन्तः अ८ भवति उक्तम् नमस्ते संसार इति ।
    चरः क्रमः ॱॱ न६४ भवति ० ।
    यावत् क्रमः न्यूनम् सन्देश ॱ दैर्घ्य आदि
        चरः ग ॱॱ न६४ भवति अष्टकॱमुद्रणम् सन्देश अङ्कः क्रमः अन्तः ।
        क्रमः भवति क्रमः योगः १ ।
    इति
    चरः घ ॱॱ न६४ भवति अष्टकॱमुद्रणम् १० ।
    प्रत्यागमनम् ० ।
इति

```console
$ tools/t1-build.sh --entry नमस्कारः मुख्यम् -o prog.elf नमस्कारः.t1
$ tools/t1-run.sh prog.elf
नमस्ते संसार
```

The build also interprets your program and compares it with the native run, and refuses the image if they disagree. Output shown is the program's own text; build progress goes to stderr and is not reproduced here.

### Where next

The larger worked examples (audio, image, protein, video) are at <https://paramtatv.github.io/sassembly/learn.html>.

---

### At a glance

| | |
|---|---|
| **Stage 2 == Stage 1** | byte-identical; v1.2 image size `1,146,370` octets; v1.1.0: `951,146` octets |
| **the compiler** | 21 `.t1` sources, 48,996 lines, written in Sassembly |
| **target** | bare-metal RISC-V RV64, no LLVM, no external toolchain |
| **in a browser** | [playground](https://paramtatv.github.io/sassembly/playground.html) — about 612 KB of wasm, no server |
| **measured** | 2026-10-10, from this repository |
| **status** | v1.2.1 (release notes below; figures other than the Stage 2 size and package hashes are as measured for v1.1.0) — the language and its compiler are complete; known gaps: HOLE-WEB (the web build and page checks cannot run without the retired wasm toolchain); v1.2 has native packages for three targets (Linux aarch64 is not shipped in v1.2.1) (see [CHANGELOG.md](../CHANGELOG.md)) |

### Contents

0. [Install](#install) · [Write your first program in Sanskrit](#write-your-first-program-in-sanskrit)
1. [The claim, and how to check it](#the-claim-and-how-to-check-it)
2. [What is new since v0.4.0](#what-is-new-since-v040)
3. [What this cannot do](#what-this-cannot-do) · [LIMITS.md](../LIMITS.md), the verified limits with a command for each
4. [What a program can do today](#what-a-program-can-do-today)
5. [It runs in a browser](#it-runs-in-a-browser)
6. [A first look at the language](#a-first-look-at-the-language)
7. [The heap already exists](#the-heap-already-exists)
8. [Verification](#verification)
9. [Reading the source](#reading-the-source)
10. [Two things a reader will notice](#two-things-a-reader-will-notice)
11. [Status and stability](#status-and-stability)
12. [The study group](#the-study-group)
13. [Licence](#licence)
14. [Build from source](#build-from-source) · [Networking](#networking)

---

## The claim, and how to check it

The interesting property of a self-hosting compiler is a fixpoint: if you
compile the compiler with itself, you should get the compiler back. Not an
equivalent binary — *the same bytes*.

```
Stage 1   the compiler's 21 sources, compiled by the interpreted compiler
Stage 2   Stage 1 running natively on RISC-V, compiling those same 21 sources
```

**v1.1.0, measured 2026-10-10 with no Rust.** The v1.1.0 Stage 1 is `sassembly-v1.1.0-stage1.elf`: 951,146 octets, sha256
`e0adbb0ff066d6bc2c024fd647c5e3b6c888c94068c58d5921e8ce8a89cd46c6`. Translated for a Linux x86-64 host and run natively, it compiled this
repository's 21 sources (48,996 lines, packed by `tools/pack-corpus.sh`) and halted with `status: Some(1200)` (BUILT). The output was itself,
byte-identical. To repeat it from a native package, with no Rust:

```sh
sh tools/pack-corpus.sh corpus.blob crates/sadhana-t1/src/*.t1
env -u YANTRA_INPUT_ENTRY YANTRA_INPUT=corpus.blob YANTRA_INPUT_NAME=शृङ्खला YANTRA_RAM=2684354560 \
    sassembly-native-v1.1.0-TARGET/lib/stage1.native > sink 2> log     # log: halt ... status: Some(1200)
```

The image is the octets from the first `\x7fELF` in `sink` up to, but not including, its last octet (as `bin/sassembly-build` cuts it):

```sh
off=$(LC_ALL=C grep -abo "$(printf '\177ELF')" sink | head -n 1 | cut -d: -f1); len=$(wc -c < sink | tr -d ' ')
head -c $((len - 1)) sink | tail -c +$((off + 1)) > s2.elf
cmp s2.elf sassembly-v1.1.0-stage1.elf && echo FIXPOINT HOLDS
```

`tools/t1-build.sh` makes a Stage 1 the same way: `stage1_native` in `tools/t1-native-lib.sh` runs stages A, B and C, and requires B == C.

| quantity | value |
|---|---|
| the Stage 1, compiling its own sources | **byte-identical** to itself |
| image size | **951,146 octets** in v1.1.0 (v1.0.2: 923,042; v0.4.0: 1,399,434) |
| sources | **21** `.t1` files, 48,996 lines (v1.1.0) |


### A separate result: the whole corpus as one running image

Distinct from the fixpoint, and worth stating separately because the numbers get
confused:

**Measured 2026-09-18** — 21 sources, 21 objects linked into one image of
**1,373,231 octets**, which *runs*: `halt Finisher { value: 21845, status:
Some(0) }`, 1,763 s.

> [!WARNING]
> That is a different artifact from the fixpoint image (1,399,434 octets in v0.4.0, 923,042 in v1.0.2, 951,146 in v1.1.0), built on
> a different date. **Neither number is a typo for the other.**

---

## What is new since v0.4.0

`v1.0.0` completes the language. For a reader new to the project, the short
version is that a Sassembly program can now do arithmetic safely, use vectors,
read and write files (from a host that grants a root directory; see the note below), and talk over a socket, and the compiler that makes all of
that possible still compiles itself to the same bytes.

* **Vectors and matrices.** The RISC-V V extension runs in `yantra`, the compiler
  lowers vector operations to it, and there is matrix and tensor syntax. The
  vector words are call forms, not keywords (ADR-0043), so no existing program
  changed meaning.
* **One integer meaning on every engine.** The interpreter and the native engines
  agree on integer semantics. *Checked* operators (`अष्टकॱसुरक्षितयोगः` and its
  siblings) halt with a named refusal instead of an opaque fault: `0x355`
  out-of-bounds read, `0x35b` aliasing, `0x35c` overflow, `0x35d` out-of-bounds
  write, `0x35e` division by zero. Unsigned runs (`न३२`) load zero-extended.
* **Devanagari-8 (ADR-0044).** A data literal (`वर्णाष्टकम्`) stores one octet per
  letter: 35% smaller on the measured data.
* **Symbol lookup.** The linker keeps a hashed name table.
* **The same answer everywhere.** One image executes the same instruction count on
  x86-64, on aarch64 and in the browser through `yantra-wasm`.
* **Devices.** On `yantra`: a file window (`पत्रम्`) that reads and writes **only when the host grants a root directory** —
  `yantra-run --files DIR` grants one (v1.0.1; v1.0.0's release `yantra-run` granted none and refused every file request),
  command-line arguments, a clock and a socket delivered at waits, cooperative
  threads, and virtio-gpu 2D. The fixpoint script refuses any compiler image that touches the
  socket, reads the retired-instruction counter or declares threads, so none of
  them can make the fixpoint a statement about its environment.
* **A smaller image.** The fixpoint image is **923,042 octets**, 34.1% smaller than
  v0.4.0's 1,399,434.

Not in this release: compiling Sanskrit to web pages, and a GPU compute path
(ADR-0045 is a design only). See the [v1.0.0 announcement](../ANNOUNCEMENT-v1.0.0.md).

---

## What this cannot do

Stated first, and in full, because a self-hosting compiler invites the
assumption that a general-purpose toolchain comes with it. It does not.

This table is a summary of [LIMITS.md](../LIMITS.md), which keeps only verified results and the command to repeat each check. Its section 1 is the v1.2 refresh (49 native-versus-interpreter probes on `aarch64-macos`); its section 2 was verified on the four v1.1.0 native targets and not re-run for v1.2. The Rust tests that earlier versions of this table cited are not in this tree.

| capability | available today | native or interpreter |
|---|---|---|
| **open and read a named file** | yes, inside a granted root: `tools/t1-run.sh --files DIR` or `YANTRA_FILES=DIR` (a package's `bin/sassembly-run` takes only `YANTRA_FILES=DIR` and refuses every flag; `--files` is `tools/t1-run.sh` only, lines 19-20 and 309-311 at the v1.2.1 pin). With no grant every request is refused by name. A path that escapes the root (`..`, absolute, symlink out) is refused | native and `yantra-run` |
| **write a file** | yes, the same root and the same refusals | native and `yantra-run` |
| **append, delete or list files** | no: the only file builtins are `अष्टकॱपत्रम्` (read) and `अष्टकॱपत्रलेखनम्` (write) | — |
| **command-line arguments** | yes; the program's path is argument 0 | native and `yantra-run` |
| **environment variables, stdin, spawning a process** | no builtin | — |
| **clock** | only as a value delivered at a wait and recorded in an event log, so a run can be replayed exactly; there is no sleep | recording native and `yantra-run`; replay `yantra-run` only |
| **threads** | cooperative only (1 to 64): the host switches threads at waits and never preempts | `yantra-run` only; a native package refuses a threaded image by name |
| **floating point, vectors** | 64-bit F and D: yes. Vectors (the e64 subset): interpreter only | floats native; vectors `yantra-run` |
| **sockets** | one loopback TCP client (`--listen`), served at waits; the log replays without a network | `yantra-run` only |
| **network frames, UDP, DNS** | a frames-only device (`--net-peer PATH`, `--net-tap` on Linux) and a `.t1` stack in `spec/net/` (Ethernet, ARP, IPv4, ICMP echo, UDP, a DNS client); not re-verified for v1.2 | `yantra-run` only |
| **outbound TCP, TLS, HTTP, IPv6, DHCP** | no | — |
| **entropy source** | no hardware source; a pool file `.entropy` in the granted root, drawn through the library | native and `yantra-run` |
| **Windows** | no build in v1.2.1 | — |
| **standard library** | `lib.t1` is fifteen lines of comments and declares no module, so nothing can import it | — |

What the clock, thread and socket windows do, and do not do, is set out in
[NETWORKING.md](../NETWORKING.md). The earlier question of how a program that
cannot wait could use a network is kept as history in
[WHY-NO-NETWORKING.md](../WHY-NO-NETWORKING.md) (ADR-0040).

---

## What a program can do today

All of the following were measured; the guard tests named were in the v1.0.2 Rust suite, which is removed from this tree in v1.2:

| capability | measured | guard |
|---|---|---|
| compute, branch, loop, records, arenas | `status: Some(55)` = Σ1..10 | — |
| compile a fresh program | **13.4 s**, 65,832-octet ELF | — |
| **read the input it was given** | `status: Some(2289)`, the exact octet sum of a 25-byte file | `t1_user_input_interface.rs` (v1.0.2 Rust suite; not in this tree) |
| **allocate dynamically** | a run grown to 5,000 elements and summed | `t1_user_allocation.rs` (v1.0.2 Rust suite; not in this tree) |
| **print to the console** | `HI!\n`, asserted from **both** engines | `t1_user_console.rs` (v1.0.2 Rust suite; not in this tree) |
| return a result | the finisher status — **48 bits** (the finisher word above its low 16 bits) | a run: status `281474976710652` = 2^48 − 4 |

Two footnotes that will otherwise cost you an afternoon:

> [!CAUTION]
> **The status is 48 bits.** It is the finisher word shifted right by 16, so an answer up to
> 2^48 − 1 comes back exactly; the low 16 bits of the word are the pass/fail code (`0x5555`, `0x3333`).

> [!NOTE]
> **"Reading input" is not a file API.** The host writes the file's octets *into
> RAM before the program starts*, locating the slots by scanning memory for a
> magic word. There is no port and no syscall. That is why it costs nothing, and
> also why it does not generalise: naming a file requires the program to ask the
> host something *while running*.

---

## It runs in a browser


> The playground and the `.sas` assembler are the v1.0.2 builds; their wasm crates are not part of this tree.

New in v0.3.0, and the shortest way to see the thing work:

**<https://paramtatv.github.io/sassembly/playground.html>** — type Devanagari
assembly, press चालय, and the page assembles it and executes it in your tab.

Two crates compiled to wasm do the whole of it:

| | | |
|---|---|---|
| `crates/sadhana-wasm` | **420 KB** (430,275 bytes) | Devanagari assembly → ELF |
| `crates/yantra-wasm` | **192 KB** (196,737 bytes) | an RV64 machine that runs the ELF |

Both are instantiated with an **empty import object**. That is the claim rather
than an omission: the page grants them no syscalls, no clock and no network,
because there is nothing for them to ask for.

Build the standalone page yourself, as one self-contained file with no server: see [Build from source](#build-from-source).

**Measured 2026-10-07 with `tools/build-sassembly-web.sh` on a Linux x86-64
host, from this repository's tree:**

```
  namaste      proof 904 bytes  sha256 4032492520bbed48
  bare-metal   proof 912 bytes  sha256 7b0e6802889d7b01
  atithi       app   776 bytes  sha256 445524aa772c833b
  wasm         196737 bytes
  sadhana-wasm 430275 bytes
wrote sassembly.html (1422025 bytes) — open it directly, no server needed
```

The sizes depend on the Rust toolchain that built them (this one was a nightly),
so expect them to differ by a few percent elsewhere.

> [!NOTE]
> **The browser assembles `.sas`, not `.t1`.** This is Sassembly *assembly* —
> the layer with kāraka sigils on operands. The `.t1` systems language the
> compiler itself is written in is **not** compiled in the browser; that needs
> `t1_image` and the `spec/` tables. The page says so rather than leaving you to
> discover it from a refusal.

One detail worth knowing before you write your own: a bare-metal **proof** is
linked at the reset vector and a hosted **application** at `0x2000_0000`
(`spec/application-load.tsv`), because the reset vector sits inside the
supervisor's own gigabyte. Assemble an application at the wrong one and the
refusal arrives from the *loader*, a stage later, talking about superpages.
`Sadhana.BARE_METAL` and `Sadhana.APP_LOAD` in `web/sadhana.mjs` are those two
addresses.

---

## It computes with real numbers

`v0.4.0` gave the language floating point: the `प्लव` type, F and D in the
machine, and — the part that is worth a section — **arithmetic that a machine this
project did not write agrees with.**

```ebnf
float_type = "प" , ( "३२" | "६४" ) ;        (* प्लव *)
```

`प६४` is a double, `प३२` a single. The letter is the initial of `प्लव`, the way
`अ` is of `अंश` and `न` of `निर्ऋण` — a type letter here is always the initial of a
chosen word with a published derivation, which is why moving the root moved the
letter (`docs/adr/0042`).

### Two machines, one answer

`oracle/float-oracle.sas` is a Sassembly program that is its own oracle. Each of
its six checks computes a result, moves the **bit pattern** into an integer
register with `प्लवसंचारः`, and branches on an integer compare. So the verdict
never rests on a float comparison — a wrong `fadd.d` cannot be hidden by an
equally wrong `feq.d`, which is exactly the shape of the one real defect the F/D
implementation had.

```sh
tools/check-float-oracle.sh
```

```console
ok  float arithmetic agrees on two machines — yantra and qemu-system-riscv64
    yantra: halt 0x5555 in 34 executed instructions
    qemu:   exit 0 (the program's own finisher write decides)
```

`1.0 + 2.0 == 3.0` exactly · `2.0 × 3.0 == 6.0` · `6.0 − 3.0 == 3.0` ·
`√4.0 == 2.0` · and `प्लवसमम्` answering १ on equal operands **and ० on unequal**,
so the fifth check cannot pass vacuously.

It needs `qemu-system-riscv64`. Without it the script exits 77 — `CANNOT RUN` —
rather than passing, because running only `yantra` would be this repository
agreeing with itself.

### The encodings are checked against GNU binutils

`spec/conformance-t0.tsv` is generated against `riscv64-elf-as`, and the generator
**returns non-zero without writing the file** if the assembler rejects a case. So
every row in it is one GNU binutils agreed to. All 62 float rows are driven
through the compiler's own encoder:

```
METRIC t1_float_oracle_cases 432   families 62   refused 0   disagreements 0
```

`flw`/`fld`/`fsw`/`fsd` at 28 cases each, and the four fused-multiply forms at 6
per width.

### There is no decimal float literal, on purpose

`३ॱ१४१५९` will be refused. Decimal-to-binary conversion in the front end would put
host-dependent rounding between a source file and the bits it denotes, and
bit-exact determinism is the property this compiler exists to have. Floats enter
as their exact IEEE octets and are reinterpreted:

```
॥ अष्टाष्टकाः ०षोड्३ऊऊ००००००००००००० ॥     ॰ 0x3FF0000000000000 — 1.0
प्लवाहारःॱप६४ प्लव०म् क्षणिक६त् ०न ।
```

Which is what a conformance check wants anyway: no rounding sits between the
source and the assertion. `oracle/float-oracle.sas` is written this way and is
worth reading as the worked example.

**Non-RNE arithmetic HALTS rather than approximating.** A rounding mode the machine
does not implement is a refusal, not a guess.


## A first look at the language

A whole routine from the compiler itself — [`ashtaka.t1`](../crates/sadhana-t1/src/ashtaka.t1),
the octet arena. It pushes *n* zero octets and answers how many it wrote:

```
॰ push संख्यानम् zero octets — Vec::resize(len + n, 0): the padding of
॰ `स्थानम्` and the eight an address reserves (ADR-0013). Returns how many
॰ it wrote, so a caller that asked for none is told none, not ०-as-absent.
सार्वजनिक वृत्तिः शून्याष्टकयोजनम् आदाय संख्यानम् ॱॱ न६४ ददाति न६४ आदि
    चरः क्रमः ॱॱ न६४ भवति ० ।
    यावत् क्रमः न्यूनम् संख्यानम् आदि
        चरः लिखितम् ॱॱ न६४ भवति अष्टकयोजनम् ० ।
        क्रमः भवति क्रमः योगः १ ।
    इति
    प्रत्यागमनम् संख्यानम् ।
इति
```

Every word in it:

| word | what it means |
|---|---|
| `सार्वजनिक` | public — visible outside this module |
| `वृत्तिः` | routine |
| `आदाय` | *taking* — the parameters follow |
| `ॱॱ` | the sigil that opens a **type** position |
| `न६४` | a 64-bit unsigned number |
| `ददाति` | *gives* — the return type follows |
| `आदि` … `इति` | begin … end, the only block delimiters |
| `चरः` | a local, declared with its type and an initial value |
| `भवति` | *becomes* — assignment, and the initialiser in a declaration |
| `यावत्` | while |
| `न्यूनम्` | is less than |
| `योगः` | plus |
| `प्रत्यागमनम्` | return |
| `।` | the danda, ending a statement |
| `॰` | opens a margin — a comment to end of line |

`अष्टकयोजनम् ०` is a call: one argument, written by juxtaposition, no brackets.
There is no English in any of it, and no positional convention to memorise — the
sigil says what each operand *is*.

---

## The heap already exists

The image's `.bss` declares ~537 MB, which looks like a defect and is not. Of
that, the 21 objects contribute **211,248 octets — 0.04%**. The remaining
536,870,912 is 2²⁹ exactly: `यन्त्ररचनाष्टकाः`, a **512 MiB record region**
declared at `yantrotsarjana.t1:1834` and sized in 2026-09 from a measurement (the
first whole-corpus native compile reached 353,242,600 octets of high water; 512
MiB is 1.5× that).

**The `.bss` *is* the heap.** Run growth bumps a cursor into that region with the
existing load/store primitives — "no new kind" (`ir.t1:604`). A bump allocator
needs no new linker symbols.

---

## Networking

A program can serve one TCP client on the loopback interface under `yantra-run`, with every outside event recorded in a log that replays exactly. v1.1.0-alpha adds a frames-only network device and a `.t1` stack above it (Ethernet, ARP, IPv4, ICMP echo, UDP, DNS); there is no TCP, TLS or HTTP. [NETWORKING.md](../NETWORKING.md) states what exists, what does not, and a verified echo example under [`examples/networking/`](../examples/networking/).

---

## Verification

```sh
tools/selfcheck/build.sh && tools/selfcheck/run.sh     # native .t1 self-check suite
tools/selfcheck/build-refuse.sh                        # build refusals
```

**Measured 2026-10-10, natively, on a Linux x86-64 host:** 80 programs equal to `tools/selfcheck/expected.tsv`, and 23 build refusals equal to `tools/selfcheck/refuse/expected.tsv`, in 3.8 to 9.4 s wall on a loaded host (three runs). By `run.sh`'s default, three of the programs (`float_ieee`, `file_read` and `file_roundtrip`) run under the pinned `yantra-run`; the other 77 run natively. `tools/selfcheck/BUDGET.md` sets the budget.

The Rust test suite (`cargo test --workspace --release --no-fail-fast`) was last measured for v1.0.2: 2,475 passed, 0 failed, 127 ignored. The Rust suite is removed from this tree in v1.2.

---

## Reading the source

```
crates/sadhana-t1/src/   the 21 .t1 sources — this is the compiler
tools/                   the build, run, fixpoint and self-check scripts
web/                     the hand-written glue: no wasm-bindgen, no generated bindings
tools/                   t1-build.sh, t1-run.sh, release-native.sh, selfcheck/, native-spike/ (the translator), pack-corpus.sh
```

Two conventions are worth knowing before opening a file, because both are easy
to misread:

* `ॱॱ` marks a **type** position; `॰` opens a **margin** (a comment). They are
  distinct glyphs and a grep that conflates them finds the wrong lines.
* Devanagari **sandhi** fuses compounds at boundaries, so a routine's emitted
  label is often *not* the spelling in its source. `खण्डवृद्धिः` appears in no
  source file at all — it is synthesised per module by `ir.t1:645`.

---

## Two things a reader will notice

<details>
<summary><strong>Some comments point at files that are not here.</strong></summary>

<br>

A few comments reference `.loop/STATE.md`, `.loop/ASSUMPTIONS.md` or
`.loop/METRICS.tsv` — the private project's decision log, where a measurement or
a ruling was recorded. They are provenance markers, not broken code.

The same goes for margins citing "doc 03 §6" or "doc 18 §0" — internal design
documents — and for row ids such as `W-381`. Nothing in the code depends on
reading them.

Some margins in the `.t1` sources named hosts, sessions and sibling projects;
those names were reworded for this release. A margin is not code, and
the fixpoint figures above were measured on the sources exactly as published
here.

</details>

<details>
<summary><strong>The crate names are Sanskrit too.</strong></summary>

<br>

`sadhana-t1` holds the 21 Sassembly sources that are the compiler.

</details>

---

## Status and stability

This is version **v1.2.1**, generally available (see [General Availability](#general-availability) and [CHANGELOG.md](../CHANGELOG.md)): the language and its compiler are complete. Interfaces around them can still change. Outside the compiler, nothing here is stable: not the tool names, not
the object format. The fixpoint is the result; the interfaces
around it are scaffolding for reaching it.

The compiler is two stages —
`src --मण्डलसङ्कलनम्--> asm --पाठवस्तुरचना--> object` — and feeding source to
stage 2 is an error, not a shortcut.

---

## The study group

<p align="center">
  <a href="https://discord.gg/XvYvXR8HAh"><img src="../assets/btn-discord.png" alt="Join the study group on Discord · अध्ययनसङ्घः" width="344"></a>
</p>

There is a Discord for reading this compiler together —
**<https://discord.gg/XvYvXR8HAh>**.

It is for people who want to work through the sources rather than watch from
outside: how a `यदि` arm becomes a block, why `अष्टकॱमुद्रणम्` is a store and
not a call, what a kāraka sigil buys over positional operands, and how the
fixpoint is actually measured. The 21 `.t1` files are the whole compiler and
they are readable — but they are readable in Sanskrit, and reading them in
company is faster than reading them alone.

Bring a question about a specific line. That works better here than a general
one.

---

## Build from source

v1.2 is pure Sassembly: the Rust crates are removed from this tree. `tools/t1-build.sh` and `tools/t1-run.sh` build and run `.t1` natively; `tools/fixpoint.sh` runs Stage 1, Stage 2 and the byte comparison; `tools/selfcheck/build.sh && tools/selfcheck/run.sh` is the self-check suite. The v1.0.2 Rust archives (above) remain the route for `.sas` and the browser build.

---

## Licence

**AGPL-3.0-only from v1.0.2.** See [LICENSE](../LICENSE). Copyright (c) 2026 परमतत्व.
A commercial licence is available from the copyright holder: see
[COMMERCIAL-LICENSE.md](../COMMERCIAL-LICENSE.md) (paramtatv@fastbuilder.ai).
Third-party files keep their own licences, listed in [NOTICE](../NOTICE).

**Releases v0.2 to v1.0.1 remain MIT**, as published; their tags and release
assets are unchanged.

The licence file sits in this directory, not at the enclosing repository's root,
and that is deliberate: the wider project this compiler was extracted from is
private and not for distribution. The licence covers **what is published here** —
the Sassembly sources, the driver, the emulator and the tools needed to reproduce
the fixpoint — and nothing else.

<p align="center">
  <br>
  <a href="https://paramtatv.github.io/sassembly/">docs</a> ·
  <a href="https://discord.gg/XvYvXR8HAh">study group</a> ·
  <a href="../NETWORKING.md">networking</a> ·
  <a href="../WHY-NO-NETWORKING.md">ADR-0040</a> ·
  <a href="../ANNOUNCEMENT-v1.0.0.md">v1.0.0 announcement</a> ·
  <a href="../ANNOUNCEMENT-v0.4.0.md">v0.4.0 announcement</a> ·
  <a href="../ANNOUNCEMENT-v0.2.0.md">v0.2.0 announcement</a>
  <br><br>
  <sub>सद्गुरुचरणेषु समर्पणम्</sub>
</p>
