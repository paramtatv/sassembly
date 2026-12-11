<p align="center">
  <img src="assets/banner.png" alt="संस्कृतयन्त्रम् · Sassembly — a grammar-based instruction set. Stage 2 == Stage 1, byte for byte." width="100%">
</p>

<p align="center">
  <img src="assets/readme/hero.png" alt="Sassembly: a self-hosting compiler written in Sanskrit Sassembly, with kāraka operand roles, targeting RISC-V RV64" width="100%">
</p>

<p align="center">
  <a href="docs/reference.md#status-and-stability"><img src="https://img.shields.io/badge/version-v1.2.1-A63A21?style=flat-square&labelColor=2B2521" alt="version v1.2.1"></a>
  <a href="#licence"><img src="https://img.shields.io/badge/licence-AGPL--3.0-A63A21?style=flat-square&labelColor=2B2521" alt="licence AGPL-3.0-only"></a>
  <a href="#how-the-compiler-proves-itself"><img src="https://img.shields.io/badge/target-RISC--V%20RV64-1F6F6B?style=flat-square&labelColor=2B2521" alt="target RISC-V RV64"></a>
  <a href="https://paramtatv.github.io/sassembly/"><img src="https://img.shields.io/badge/docs-paramtatv.github.io%2Fsassembly-1F6F6B?style=flat-square&labelColor=2B2521" alt="documentation"></a>
</p>

<p align="center">
  <a href="https://discord.gg/XvYvXR8HAh"><img src="assets/btn-discord.png" alt="Join the study group on Discord · अध्ययनसङ्घः" width="344"></a>
</p>

<p align="center">
  <a href="https://paramtatv.github.io/sassembly/">docs and playground</a> ·
  <a href="docs/README.md">guides</a> ·
  <a href="docs/reference.md">full reference</a> ·
  <a href="LIMITS.md">limits</a> ·
  <a href="CHANGELOG.md">changelog</a> ·
  <a href="https://discord.gg/XvYvXR8HAh">study group</a>
</p>

---

**Sassembly · संस्कृतयन्त्रम्** is an instruction set architecture and a systems language whose keywords are Sanskrit words and whose operand roles are marked by **kāraka sigils** rather than by position. Its compiler is written in Sassembly, targets bare-metal **RISC-V RV64** with no LLVM and no external toolchain, and compiles itself to a **byte-identical copy of itself**. Native packages build and run programs on Linux and macOS with no Rust and no emulator. It is designed to be **AI-native** and **safe**: every mistake has a name, and a bad access halts with a named refusal instead of an opaque fault.

<p align="center"><img src="assets/readme/features.png" alt="Why Sassembly: AI-native, safe, efficient, for everyone" width="100%"></p>

## Install

Each native package holds the v1.2 Stage 1 compiler and the RV64-to-native translator, translated ahead of time for the target. It needs only POSIX `sh`, `awk`, `od`, `grep` and `sha256sum` or `shasum`. Packages are attached to the [v1.2.1 release](https://github.com/paramtatv/sassembly/releases/tag/v1.2.1-1) for Linux x86-64, macOS arm64 (Apple silicon) and macOS x86-64 (Intel).

```sh
V=v1.2.1; T=sassembly-native-$V-TARGET.tar.gz       # TARGET: x86_64-linux, aarch64-macos, x86_64-macos
gh release download $V -R paramtatv/sassembly -p "$T" -p SHA256SUMS-$V
grep " $T\$" SHA256SUMS-$V | sha256sum -c -          # macOS: ... | shasum -a 256 -c -
tar xzf $T && cd sassembly-native-$V-TARGET
bin/sassembly-build -o n.elf example/namaste.t1 && bin/sassembly-run n.elf
```

Checksums, the macOS Gatekeeper note and building from a checkout are in [Getting started](docs/getting-started.md).

## Your first program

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

Compile and run it natively (from a package, use `bin/sassembly-build` and `bin/sassembly-run`):

```console
$ tools/t1-build.sh --entry शृङ्खला स्वपरीक्षास्वप्रतिबिम्बम् -o prog.elf शृङ्खला.t1
$ tools/t1-run.sh prog.elf
नमस्ते संसार
[exit status 0]
```

More programs, a loop with an array, the `.sas` assembler form and naming your own entry are in [Getting started](docs/getting-started.md).

## How the compiler proves itself

<p align="center"><img src="assets/readme/pipeline.png" alt="Stage 1, the compiler's 21 sources compiled, runs natively and compiles the same 21 sources into Stage 2; Stage 2 equals Stage 1, byte for byte" width="100%"></p>

A self-hosting compiler has a fixpoint: compile the compiler with itself and you get the compiler back. Not an equivalent binary, but **the same bytes**.

- **Stage 1** is the compiler's own `.t1` sources, compiled.
- **Stage 2** is Stage 1 running natively, compiling those same 21 sources.
- **Stage 2 == Stage 1**, byte-identical. The v1.2 Stage 1 image is **1,146,370 octets**.

`tools/fixpoint.sh` runs Stage 1, Stage 2 and the byte comparison. The full procedure, with the commands to repeat it from a native package, is in [Safety and verification](docs/safety-and-verification.md).

## Roles, not positions

<p align="center"><img src="assets/readme/karaka.png" alt="Kāraka sigils: म् write here, न read from, त् load from this address, य् store to this address, ए at or in" width="100%"></p>

In most assembly languages the order of operands decides which one is read and which one is written. In Sassembly, each operand carries a **kāraka sigil** that names its grammatical role: `म्` (कर्म, write here), `न` (करण, read from), `त्` (अपादान, load from this address), `य्` (सम्प्रदान, store to this address) and `ए` (अधिकरण, at or in). So `कम्` is "into क" and `कन` is "from क". There is no source and destination order to remember, and memory operands need no brackets. More in the [Language tour](docs/language-tour.md).

## Guides

| Guide | What it covers |
|---|---|
| [Getting started](docs/getting-started.md) | Install, checksums, building from a checkout, first `.t1` and `.sas` programs, naming your entry, the browser playground |
| [Language tour](docs/language-tour.md) | Keywords, kāraka sigils and roles, types, the heap and arrays, real numbers, the project at a glance |
| [Safety and verification](docs/safety-and-verification.md) | Named refusals, checked arenas, file grants, event-log replay, the fixpoint and how to check it, GNU binutils conformance, the self-check suite, limits |
| [For AI agents](docs/for-ai-agents.md) | Why Sassembly is AI-native, named diagnostics, how a model should write Sassembly, deterministic replay |
| [Full reference](docs/reference.md) | The complete technical reference that used to be this README |
| [LIMITS.md](LIMITS.md) | What a v1.2 program can and cannot do, with a command to verify each row |
| [CHANGELOG.md](CHANGELOG.md) | Release notes from v1.1.0 onward; earlier releases are in the `ANNOUNCEMENT-*.md` files |

All guides are listed in [docs/README.md](docs/README.md).

## The Sanskrit stack

Sassembly is the base of an ecosystem written in Sassembly:

- **Sassembly**: this repository. The language and its self-hosting compiler, with a [browser playground](https://paramtatv.github.io/sassembly/playground.html).
- **[KoshaDB](https://github.com/paramtatv/kosha)**: a multi-model database for tables, vectors, a property graph and text, which speaks the PostgreSQL wire protocol.
- **[Pravaha](https://github.com/paramtatv/pravah)**: an HTTP/1.1 server and application framework.

## The study group

There is a Discord for reading this compiler together: **<https://discord.gg/XvYvXR8HAh>**. It is for people who want to work through the sources: how a `यदि` arm becomes a block, why `अष्टकॱमुद्रणम्` is a store and not a call, what a kāraka sigil buys over positional operands, and how the fixpoint is measured. Bring a question about a specific line.

## Licence

**AGPL-3.0-only from v1.0.2.** See [LICENSE](LICENSE). Copyright (c) 2026 परमतत्व. A commercial licence is available from the copyright holder: see [COMMERCIAL-LICENSE.md](COMMERCIAL-LICENSE.md). Third-party files keep their own licences, listed in [NOTICE](NOTICE). Releases v0.2 to v1.0.1 remain MIT, as published.

<p align="center">
  <sub>सद्गुरुचरणेषु समर्पणम्</sub>
</p>
