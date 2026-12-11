<img src="../assets/readme/banner-language.png" alt="A tour of the Sassembly language" width="100%">

# Language tour

Sassembly is an instruction set architecture and a systems language whose keywords are Sanskrit words and whose operand roles are marked by kāraka sigils. This guide walks through the keywords, the sigils, the types, memory and numbers.

## Contents

1. [Two layers](#1-two-layers)
2. [Keywords: a routine, word by word](#2-keywords-a-routine-word-by-word)
3. [Kāraka sigils: roles, not positions](#3-kāraka-sigils-roles-not-positions)
4. [Types](#4-types)
5. [Arrays and the heap](#5-arrays-and-the-heap)
6. [Real numbers](#6-real-numbers)
7. [No decimal float literal, and why](#7-no-decimal-float-literal-and-why)
8. [What a program can reach](#8-what-a-program-can-reach)
9. [Reading the source](#9-reading-the-source)
10. [At a glance](#10-at-a-glance)

## 1. Two layers

- **`.sas`** is the assembler form (T0): one instruction per line, operands marked by kāraka sigils. Its grammar is [`spec/grammar-t0.ebnf`](../spec/grammar-t0.ebnf).
- **`.t1`** is the systems language (T1): routines, loops, arrays, modules. Its grammar is [`spec/grammar-t1.ebnf`](../spec/grammar-t1.ebnf). The compiler is written in `.t1`.

The source has no English in it.

## 2. Keywords: a routine, word by word

Here is a whole routine from the compiler itself, [`ashtaka.t1`](../crates/sadhana-t1/src/ashtaka.t1), the octet arena. It pushes *n* zero octets and answers how many it wrote:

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

`अष्टकयोजनम् ०` is a call: one argument, written by juxtaposition, with no brackets. There is no positional convention to memorise.

The examples in [Getting started](getting-started.md) use a few more words: `मण्डलम्` opens a module, `आयातः` imports one, `यदि` is if, and `उक्तम् … इति` quotes a string.

## 3. Kāraka sigils: roles, not positions

In Sanskrit grammar a kāraka is the role a noun plays in an action. In Sassembly, every operand of a `.sas` instruction ends in a sigil that states its role. The grammar ([`spec/grammar-t0.ebnf`](../spec/grammar-t0.ebnf)) defines five:

| sigil | kāraka | role |
|---|---|---|
| `म्` | कर्म | write here (destination) |
| `न` | करण | read from (source) |
| `त्` | अपादान | load from this address |
| `य्` | सम्प्रदान | store to this address |
| `ए` | अधिकरण | at / in |

So `कम्` is "into क" and `कन` is "from क". The role lives in the token, so operand order carries no meaning and cannot be misread. Because अपादान and सम्प्रदान already mean "from" and "to" an address, memory operands need no brackets.

From [`spec/namaste.sas`](../spec/namaste.sas):

```
आहारःॱअ८ क्षणिक२म् क्षणिक१त् ०न ।
निधानम्ॱअ८ क्षणिक०य् ०न क्षणिक२न ।
```

The first line loads an octet from the address in `क्षणिक१` into `क्षणिक२`. The second stores `क्षणिक२` to the address in `क्षणिक०`.

The assembler enforces the roles by name. An operand with no sigil, a role claimed twice, or a role the instruction has no field for is each a named diagnostic in [`spec/diagnostics.tsv`](../spec/diagnostics.tsv). For example, `P04`: "every operand states its role", and `E16`: "each kāraka may be filled once". A statement is a sentence: a verb first, then its kāraka-marked arguments, ending with the danda `।`.

There is also no escape hatch to a raw encoding (rule R-02-1): a mnemonic is valid only if [`spec/mnemonics-riscv64.src.tsv`](../spec/mnemonics-riscv64.src.tsv) names it, so an unnamed instruction cannot be written at all.

## 4. Types

A type is written after the `ॱॱ` sigil. The type letter is always the initial of a chosen word:

| type | meaning |
|---|---|
| `अ८`, `अ१६`, `अ३२`, `अ६४` | signed integers (`अ` from `अंश`) |
| `न३२`, `न६४` | unsigned integers (`न` from `निर्ऋण`); `न३२` loads zero-extended |
| `प३२`, `प६४` | single and double floats (`प` from `प्लव`) |

A type letter is always the initial of a chosen word with a published derivation, which is why moving the root moved the float letter to `प` (ADR-0042).

Integers have one meaning on every engine: the interpreter and the native engines agree on integer semantics. *Checked* operators (`अष्टकॱसुरक्षितयोगः` and its siblings) halt with a named refusal instead of an opaque fault. See [Safety and verification](safety-and-verification.md).

A data literal in `वर्णाष्टकम्` (Devanagari-8, ADR-0044) stores one octet per letter: 35% smaller on the measured data.

## 5. Arrays and the heap

An array type is written `अङ्कः अन्तः` before the element type, and an element is indexed with `अङ्कः … अन्तः`. Its length is `ॱ दैर्घ्य`. In the loop example from [Getting started](getting-started.md), writing at the index equal to the length grows the array:

```
    चरः सूची ॱॱ अङ्कः अन्तः न६४ भवति ० ।
    ...
        सूची अङ्कः सूची ॱ दैर्घ्य अन्तः भवति वर्ग ।
```

The heap already exists. The compiler image's `.bss` declares about 537 MB. Of that, the 21 objects contribute **211,248 octets (0.04%)**. The remaining 536,870,912 octets is 2²⁹ exactly: `यन्त्ररचनाष्टकाः`, a **512 MiB record region** declared in `yantrotsarjana.t1`. It was sized in 2026-09 from a measurement: the first whole-corpus native compile reached 353,242,600 octets of high water, and 512 MiB is 1.5× that.

**The `.bss` is the heap.** Run growth bumps a cursor into that region with the existing load and store primitives. Nothing frees except arenas, and arena handles are checked for generation and object bounds. In v1.2 the record region is reclaimed in place, so large compiles fit. A user program's default guest RAM is 20 MiB (plus 16 MiB headroom).

## 6. Real numbers

`v0.4.0` gave the language floating point: the `प्लव` type, and F and D in the machine.

```ebnf
float_type = "प" , ( "३२" | "६४" ) ;        (* प्लव *)
```

`प६४` is a double, `प३२` a single. 64-bit floating point (F and D) runs natively in v1.2. **Non-RNE arithmetic halts rather than approximating**: a rounding mode the machine does not implement is a refusal, not a guess.

The float arithmetic is checked against a machine this project did not write. [`oracle/float-oracle.sas`](../oracle/float-oracle.sas) is a Sassembly program that is its own oracle, and `tools/check-float-oracle.sh` runs it on `yantra` and on `qemu-system-riscv64`. The details are in [Safety and verification](safety-and-verification.md).

## 7. No decimal float literal, and why

`३ॱ१४१५९` will be refused. Decimal-to-binary conversion in the front end would put host-dependent rounding between a source file and the bits it denotes, and bit-exact determinism is the property this compiler exists to have. Floats enter as their exact IEEE octets and are reinterpreted:

```
॥ अष्टाष्टकाः ०षोड्३ऊऊ००००००००००००० ॥     ॰ 0x3FF0000000000000 — 1.0
प्लवाहारःॱप६४ प्लव०म् क्षणिक६त् ०न ।
```

That is what a conformance check wants anyway: no rounding sits between the source and the assertion. `oracle/float-oracle.sas` is written this way and is worth reading as the worked example.

## 8. What a program can reach

A Sassembly program can compute, branch, loop, use records and arenas, allocate dynamically, print to the console, read and write files inside a granted root, read command-line arguments, and read the time at a wait (recorded in an event log). The program's result is the finisher status, which is **48 bits**: the finisher word shifted right by 16, so an answer up to 2⁴⁸ − 1 comes back exactly.

Some features run only under the `yantra-run` emulator: cooperative threads (1 to 64), event replay, vectors, and the loopback socket. A native package refuses them by name. The full list, with a command to check each row, is in [LIMITS.md](../LIMITS.md).

Networking is described in [NETWORKING.md](../NETWORKING.md): a program can serve one TCP client on the loopback interface under `yantra-run`, with every outside event recorded in a log that replays exactly. A frames-only network device and a `.t1` stack in [`spec/net/`](../spec/net/) cover Ethernet, ARP, IPv4, ICMP echo, UDP and a DNS client. Host setup is in [networking-host-setup.md](networking-host-setup.md), and the design records are ADR-0047 and ADR-0048 in [`docs/adr/`](adr/). The earlier question of how a program that could not wait would use a network is kept as history in [WHY-NO-NETWORKING.md](../WHY-NO-NETWORKING.md) (ADR-0040).

## 9. Reading the source

```
crates/sadhana-t1/src/   the .t1 sources — this is the compiler
tools/                   t1-build.sh, t1-run.sh, release-native.sh, selfcheck/, native-spike/ (the translator), pack-corpus.sh
web/                     the hand-written glue: no wasm-bindgen, no generated bindings
```

Two conventions are worth knowing before opening a file:

- `ॱॱ` marks a **type** position (and, in `.sas`, a label); `॰` opens a **margin** (a comment). They are distinct glyphs, and a grep that conflates them finds the wrong lines.
- Devanagari **sandhi** fuses compounds at boundaries, so a routine's emitted label is often *not* the spelling in its source. `खण्डवृद्धिः` appears in no source file at all; it is synthesised per module by `ir.t1`.

The compiler is two stages, `src --मण्डलसङ्कलनम्--> asm --पाठवस्तुरचना--> object`, and feeding source to stage 2 is an error, not a shortcut.

## 10. At a glance

| | |
|---|---|
| **Stage 2 == Stage 1** | byte-identical; v1.2 image size `1,146,370` octets; v1.1.0: `951,146` octets |
| **the compiler** | written in Sassembly, in `crates/sadhana-t1/src/` |
| **target** | bare-metal RISC-V RV64, no LLVM, no external toolchain |
| **native packages** | Linux x86-64, macOS arm64, macOS x86-64 |
| **in a browser** | [playground](https://paramtatv.github.io/sassembly/playground.html), about 612 KB of wasm, no server |
| **diagnostics** | every assembler error has a code and a term, in Devanagari and English ([`spec/diagnostics.tsv`](../spec/diagnostics.tsv)) |
| **status** | v1.2.1, generally available; the language and its compiler are complete ([CHANGELOG.md](../CHANGELOG.md)) |

---

[Guides](README.md) · [README](../README.md) · [Full reference](reference.md)
