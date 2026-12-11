<img src="../assets/readme/banner-ai.png" alt="Sassembly for AI agents" width="100%">

# For AI agents

Sassembly is an AI-native programming language. This guide explains what that means in practice, how the named diagnostics work, how a model should write Sassembly, and how deterministic replay makes agent-written code checkable.

## Contents

1. [Why Sassembly is AI-native](#1-why-sassembly-is-ai-native)
2. [Named diagnostics](#2-named-diagnostics)
3. [How a model should write Sassembly](#3-how-a-model-should-write-sassembly)
4. [Deterministic replay for agent-written code](#4-deterministic-replay-for-agent-written-code)
5. [Files to give a model](#5-files-to-give-a-model)

## 1. Why Sassembly is AI-native

A language that people and models both write has to leave no room for guessing.

- **Roles are written, not inferred.** Every operand carries its role in a kāraka sigil, so a statement reads the same to a person and to the parser. A malformed statement is malformed for the same reason in both. There is no source and destination order to get backwards.
- **Every instruction has a name.** A mnemonic is valid only if [`spec/mnemonics-riscv64.src.tsv`](../spec/mnemonics-riscv64.src.tsv) names it. There is no escape hatch to a raw encoding, so an unnamed instruction cannot be written at all.
- **Every mistake has a name.** A model that writes Sassembly is told, by name, what it got wrong ([section 2](#2-named-diagnostics)).
- **Every fault has a name.** A bad access halts with a named refusal such as `0x355` (out-of-bounds read), not an opaque fault ([Safety and verification](safety-and-verification.md#1-named-refusals)).
- **Every run can be repeated.** Outside events are recorded and replayed exactly ([section 4](#4-deterministic-replay-for-agent-written-code)).

## 2. Named diagnostics

The assembler's errors live in a table, [`spec/diagnostics.tsv`](../spec/diagnostics.tsv), not in strings scattered through the code. It has 53 rows, with codes beginning `L`, `E` and `P`. Each row has four columns:

| column | contents |
|---|---|
| `code` | a stable code, such as `P04` |
| `term` | a word from the `error` category of [`spec/lexicon.tsv`](../spec/lexicon.tsv); a term absent from the lexicon fails the build |
| `devanagari` | the message in Devanagari |
| `english` | the same message in English |

Placeholders `{0}`, `{1}`, … are substituted in order, and both languages must use the same ones, so a translation cannot drop the name of the thing at fault.

The table's own header gives the reason: given a code, a message can be translated, indexed, looked up and **repaired by a machine, because the code is stable while the prose is not**.

Some rows a model is likely to meet:

| code | term | english |
|---|---|---|
| `P02` | अपूर्णवाक्यम् | statement beginning `{0}` has no daṇḍa — every sentence ends with । |
| `P03` | अज्ञातसंज्ञा | `{0}` is not in the mnemonic registry, and R-02-1 has no escape hatch{1} |
| `P04` | अनपेक्षितचिह्नम् | `{0}` carries no kāraka — every operand states its role (D-02-C) |
| `P05` | विरुद्धम् | `{0}` and `{1}` both claim {2} — that role is filled once (करण may repeat; these may not) |
| `P09` | अनपेक्षितचिह्नम् | statement begins with `{0}`, which carries a kāraka — a sentence needs a verb first (ADR-0004) |
| `E03` | प्रकारभेदः | `{0}` operates on integers, so its type is `ॱअ…`, not `ॱ{1}…` |
| `E12` | अनपेक्षितचिह्नम् | `{0}` is a branch target and must be marked सम्प्रदान (य्) — control goes to it |
| `P29` | अतिप्रवाहः | `{0}` does not fit 64 bits — unsigned reaches १८४४६७४४०७३७०९५५१६१५, and with ऋण it reaches ऋण९२२३३७२०३६८५४७७५८०८ (W-075) |

An agent should key its repair on the `code`, not on the wording.

## 3. How a model should write Sassembly

These rules follow from the grammar and the diagnostics table. Each one avoids a named error.

1. **Mark every operand with its kāraka sigil**: `म्` write here, `न` read from, `त्` load from this address, `य्` store to this address, `ए` at or in. A bare operand is `P04` or `P10`. See the [Language tour](language-tour.md#3-kāraka-sigils-roles-not-positions).
2. **Fill each role once.** Two operands claiming the same role is `P05` or `E16`; only करण (`न`) may repeat.
3. **Put the verb first and end with the danda `।`.** A statement that starts with an operand is `P09`; one with no danda is `P02`.
4. **Mark a branch target with `य्`**, because control goes to it (`E12`).
5. **Use only registered mnemonics** from [`spec/mnemonics-riscv64.src.tsv`](../spec/mnemonics-riscv64.src.tsv). There is no `.insn` escape hatch (`P03`).
6. **Do not write a decimal float literal.** `३ॱ१४१५९` is refused. Write a float as its exact IEEE octets and reinterpret it, as [`oracle/float-oracle.sas`](../oracle/float-oracle.sas) does.
7. **Use checked operators** (`अष्टकॱसुरक्षितयोगः` and its siblings) where overflow matters, so a fault halts with a named refusal.
8. **Name the entry explicitly** when building `.t1`: `tools/t1-build.sh --entry MODULE ROUTINE -o out.elf prog.t1`.
9. **Read the exit code as a report.** `tools/t1-run.sh` and `bin/sassembly-run` exit 0 when the program's halt status is 0, and 1 otherwise.
10. **Check capabilities before using them.** Files need a granted root; threads, vectors, event replay and sockets have no native route. [LIMITS.md](../LIMITS.md) lists each with a command.

The worked programs in [Getting started](getting-started.md) are good few-shot examples: they are short, complete and their outputs are real.

## 4. Deterministic replay for agent-written code

An agent that writes code needs to know that a test result will be the same next time. Sassembly is built for that:

- **Outside events are recorded.** A program waits by calling one builtin, and the host delivers the clock or socket data at that wait. Every event is written to an event log, and the log replays exactly. Natively, `YANTRA_RECORD_EVENTS=LOG` records; under `yantra-run`, `--record-events LOG` records and `--events LOG` replays.
- **Host timing does not leak in.** From the program's side a wait is one retired instruction, so the instruction count never depends on how long the host took.
- **The same answer everywhere.** One image executes the same instruction count on x86-64, on aarch64 and in the browser through `yantra-wasm`.
- **Bit-exact numbers.** There is no decimal-to-binary rounding in the front end, and non-RNE float arithmetic halts rather than approximating.
- **No silent fallback.** With `T1_RUN_REQUIRE_NATIVE=1`, anything the native runtime cannot do is a refusal, never a silent emulator run.
- **The compiler itself is reproducible.** Stage 2 == Stage 1, byte for byte ([Safety and verification](safety-and-verification.md#6-the-fixpoint-and-how-to-check-it)).

The event and log model is described in full in [NETWORKING.md](../NETWORKING.md).

## 5. Files to give a model

| file | why |
|---|---|
| [`spec/grammar-t0.ebnf`](../spec/grammar-t0.ebnf) | the `.sas` grammar, including the kāraka sigils |
| [`spec/grammar-t1.ebnf`](../spec/grammar-t1.ebnf) | the `.t1` grammar and its keywords |
| [`spec/diagnostics.tsv`](../spec/diagnostics.tsv) | every assembler error, by code, in two languages |
| [`spec/lexicon.tsv`](../spec/lexicon.tsv) | the ratified vocabulary |
| [`spec/mnemonics-riscv64.src.tsv`](../spec/mnemonics-riscv64.src.tsv) | the instructions that can be written |
| [LIMITS.md](../LIMITS.md) | what a program can and cannot do, with a command per row |
| [`examples/limits/`](../examples/limits/) | small verified `.t1` programs, one per capability |

---

[Guides](README.md) · [README](../README.md) · [Full reference](reference.md)
