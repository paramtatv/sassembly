<img src="../assets/readme/banner-start.png" alt="Getting started with Sassembly" width="100%">

# Getting started

This guide installs Sassembly v1.2.1, builds your first programs in `.t1` and `.sas`, and points to what to read next.

## Contents

1. [Install a native package](#1-install-a-native-package)
2. [Build from a checkout](#2-build-from-a-checkout)
3. [Two layers: `.t1` and `.sas`](#3-two-layers-t1-and-sas)
4. [The smallest program, in `.t1`](#4-the-smallest-program-in-t1)
5. [A loop and an array, in `.t1`](#5-a-loop-and-an-array-in-t1)
6. [The same idea in `.sas`](#6-the-same-idea-in-sas)
7. [Name your own entry](#7-name-your-own-entry)
8. [The browser playground](#8-the-browser-playground)
9. [Where next](#9-where-next)

## 1. Install a native package

Sassembly v1.2 is pure Sassembly: there is no Rust in the tree, and none is needed to build or run a program.

Each package compiles and runs `.t1` programs natively. It holds the v1.2 Stage 1 compiler and the RV64-to-native translator, both translated ahead of time for the target, plus `bin/sassembly-build`, `bin/sassembly-run`, an example and a `SHA256SUMS` for every file. It needs only POSIX `sh`, `awk`, `od`, `grep` and `sha256sum` or `shasum`. The packages are attached to the [v1.2.1 release](https://github.com/paramtatv/sassembly/releases/tag/v1.2.1-1).

| OS | archive | sha256 |
|---|---|---|
| Linux x86-64 | `sassembly-native-v1.2.1-x86_64-linux.tar.gz` | `d427aec117b4ae7a41bc3837e92c079669d3f8cc4b515eccd6466d073239194a` |
| Linux aarch64 | `sassembly-native-v1.2.1-aarch64-linux.tar.gz` | not shipped in v1.2.1 |
| macOS arm64 (Apple silicon) | `sassembly-native-v1.2.1-aarch64-macos.tar.gz` | `4710cc63a09265a5cf1c77e755e03b8cee08dc38f4d5df7a2034f021c9bc10ee` |
| macOS x86-64 (Intel) | `sassembly-native-v1.2.1-x86_64-macos.tar.gz` | `5b1ea2e9af589c6b17204894831b5b23e74cc2c1269f83862afdffcdff9143ca` |

The sha256s are those in the release's `SHA256SUMS-v1.2.1`. There is no Windows build, and there is no Linux aarch64 package in v1.2.1.

```sh
V=v1.2.1; T=sassembly-native-$V-TARGET.tar.gz       # TARGET: x86_64-linux, aarch64-macos, x86_64-macos
gh release download $V -R paramtatv/sassembly -p "$T" -p SHA256SUMS-$V
grep " $T\$" SHA256SUMS-$V | sha256sum -c -          # macOS: ... | shasum -a 256 -c -
tar xzf $T && cd sassembly-native-$V-TARGET
bin/sassembly-build -o n.elf example/namaste.t1 && bin/sassembly-run n.elf
# macOS only, if Gatekeeper blocks the files (downloaded via a browser):
xattr -dr com.apple.quarantine .
```

## 2. Build from a checkout

```sh
git clone https://github.com/paramtatv/sassembly && cd sassembly
tools/t1-build.sh --entry MODULE ROUTINE -o out.elf prog.t1
tools/t1-run.sh out.elf
```

`bin/sassembly-run` and `tools/t1-run.sh` run an image through the native translation. The RV64-to-native translator is `tools/anuvada` over a native image. No Python or Rust is needed.

Features with no native route (atomics, threads, event replay, SMP, vectors) are refused without a `yantra-run`. They are listed in [LIMITS.md](../LIMITS.md), with the five known exit-code-only differences.

Assembling T0 `.sas` text uses the v1.0.2 `sadhana` binary from the [v1.0.2 release](https://github.com/paramtatv/sassembly/releases/tag/v1.0.2). It is not rebuilt in this tree.

## 3. Two layers: `.t1` and `.sas`

Sassembly has two layers:

- **`.sas`** is the assembler form (T0): one instruction per line, operands marked by kāraka sigils.
- **`.t1`** is the systems language (T1): routines, loops, arrays, modules.

Two facts before the examples:

- **A `.t1` is compiled by the self-hosted Stage 1 compiler**, run natively by `tools/t1-build.sh` (or `bin/sassembly-build` in a native package). The compiler takes its entry from the command line: `--entry MODULE ROUTINE`. The examples below name it explicitly.
- **Exit codes.** `tools/t1-run.sh` and `bin/sassembly-run` exit 0 when the program's halt status is 0, and 1 otherwise. That is a report, not a tool failure.

The outputs shown below are real.

## 4. The smallest program, in `.t1`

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

## 5. A loop and an array, in `.t1`

Save as `शृङ्खला.t1` (in a new directory). It puts the squares of 1 to 8 into a growing array, then walks the array, printing and summing.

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

## 6. The same idea in `.sas`

`.sas` is assembled by the v1.0.2 `sadhana` binary (the assembler is not rebuilt in this pure-Sassembly tree); no compiler image is needed. Save as `namaste.sas` (it is [`spec/namaste.sas`](../spec/namaste.sas) in the repository). It loops over a string of octets and writes each to the console.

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

Every operand carries its role: `क्षणिक०म्` is written, `क्षणिक२न` is read, `क्षणिक१त्` is loaded from and `क्षणिक०य्` is stored to. The [Language tour](language-tour.md) explains the sigils.

## 7. Name your own entry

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
```

```console
$ tools/t1-build.sh --entry नमस्कारः मुख्यम् -o prog.elf नमस्कारः.t1
$ tools/t1-run.sh prog.elf
नमस्ते संसार
```

The output shown is the program's own text; build progress goes to stderr and is not reproduced here.

In a native package, `bin/sassembly-build` takes the same `--entry MODULE ROUTINE`. With no `--entry`, the module is the first source's `मण्डलम्` name and the routine is `मुख्यम्` (`tools/release-native/sassembly-build`).

See [Safety and verification](safety-and-verification.md) for how builds and runs are checked.

## 8. The browser playground

**<https://paramtatv.github.io/sassembly/playground.html>**: type Devanagari assembly, press चालय, and the page assembles it and executes it in your tab. There is no server and nothing to install.

Two crates compiled to wasm do the whole of it:

| | | |
|---|---|---|
| `crates/sadhana-wasm` | **420 KB** (430,275 bytes) | Devanagari assembly → ELF |
| `crates/yantra-wasm` | **192 KB** (196,737 bytes) | an RV64 machine that runs the ELF |

Both are instantiated with an **empty import object**: the page grants them no syscalls, no clock and no network.

Things to know:

- **The browser assembles `.sas`, not `.t1`.** The `.t1` systems language is not compiled in the browser.
- The playground and the `.sas` assembler are the v1.0.2 builds; their wasm crates are not part of this tree.
- A bare-metal **proof** is linked at the reset vector and a hosted **application** at `0x2000_0000` ([`spec/application-load.tsv`](../spec/application-load.tsv)). `Sadhana.BARE_METAL` and `Sadhana.APP_LOAD` in [`web/sadhana.mjs`](../web/sadhana.mjs) are those two addresses.

## 9. Where next

- The larger worked examples (audio, image, protein, video) are at <https://paramtatv.github.io/sassembly/learn.html>.
- The probe programs in [`examples/limits/`](../examples/limits/) are small, verified `.t1` programs, one per capability. [LIMITS.md](../LIMITS.md) gives the command for each.
- A loopback echo server is in [`examples/networking/`](../examples/networking/); see [NETWORKING.md](../NETWORKING.md).
- Read the [Language tour](language-tour.md) next, then [Safety and verification](safety-and-verification.md).
- The compiler's own `.t1` sources are in [`crates/sadhana-t1/src/`](../crates/sadhana-t1/src/).

---

[Guides](README.md) · [README](../README.md) · [Full reference](reference.md)
