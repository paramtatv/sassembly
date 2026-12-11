<img src="../assets/readme/banner-safety.png" alt="Safety and verification in Sassembly" width="100%">

# Safety and verification

Sassembly is built so that a fault has a name, a run can be repeated exactly, and every claim comes with a command to check it. This guide covers the safety features, the self-hosting fixpoint, the conformance checks and the stated limits.

## Contents

1. [Named refusals](#1-named-refusals)
2. [Checked arenas](#2-checked-arenas)
3. [File-access grants](#3-file-access-grants)
4. [Event-log replay](#4-event-log-replay)
5. [Interpreter and native agree](#5-interpreter-and-native-agree)
6. [The fixpoint, and how to check it](#6-the-fixpoint-and-how-to-check-it)
7. [Encodings checked against GNU binutils](#7-encodings-checked-against-gnu-binutils)
8. [Floats checked on two machines](#8-floats-checked-on-two-machines)
9. [The self-check suite](#9-the-self-check-suite)
10. [Limits](#10-limits)

## 1. Named refusals

A bad access halts with a named refusal, not an opaque fault. *Checked* operators (`अष्टकॱसुरक्षितयोगः` and its siblings) and checked memory accesses halt with a refusal status:

| status | refusal |
|---|---|
| `0x355` | out-of-bounds read |
| `0x35b` | aliasing |
| `0x35c` | overflow |
| `0x35d` | out-of-bounds write |
| `0x35e` | division by zero |

These are observable from a probe. In [LIMITS.md](../LIMITS.md), the checked-operator probes `chk_add`, `chk_sub`, `chk_mul` and `chk_shl` all return 860 (`0x35c`), and `mem_grow_384m` returns 861 (`0x35d`). The entropy library refuses a short pool with 979 (`0x3d3`) and a missing pool with 978 (`0x3d2`), never zeros. The network modules name their refusals `0x35f` to `0x367` ([ADR-0048](adr/0048-the-network-names-modules-members-and-refusals-0x35f-to-0x367.md)).

The assembler's own errors are named too: each has a code and a term in [`spec/diagnostics.tsv`](../spec/diagnostics.tsv). See [For AI agents](for-ai-agents.md).

## 2. Checked arenas

Arena handles are checked for generation and object bounds. A handle carries the generation of its slot, and destroying and recreating an object moves the generation, so a handle kept across a destroy refuses instead of reaching the new object (the arena comments in `crates/sadhana-t1/src/ir.t1`). `tools/check-arena.sh` exercises the arena.

## 3. File-access grants

A program reads and writes files only inside a root that the host grants:

- From a checkout: `tools/t1-run.sh --files DIR` or `YANTRA_FILES=DIR`.
- From a package: `YANTRA_FILES=DIR` (`bin/sassembly-run` refuses every flag).

With no grant, every request is refused by name. A path that escapes the root (`..`, an absolute path, or a symlink out) is refused, with a status distinct from not-found. The only file builtins are `अष्टकॱपत्रम्` (read) and `अष्टकॱपत्रलेखनम्` (write).

## 4. Event-log replay

A run that waits on the clock is recorded in an event log and can be replayed exactly. The clock is only a value delivered at a wait, so there is no sleep and no hidden source of time. Natively, `YANTRA_RECORD_EVENTS=LOG` records; under `yantra-run`, `--record-events LOG` records and `--events LOG` replays.

The same model covers the loopback socket: every outside event is recorded, and the log replays without a network. From the program's side a wait is one retired instruction, so the instruction count never depends on how long the host took. [NETWORKING.md](../NETWORKING.md) describes the event and log model in full.

The fixpoint script refuses any compiler image that touches the socket, reads the retired-instruction counter or declares threads, so none of them can make the fixpoint a statement about its environment.

## 5. Interpreter and native agree

For v1.2, 49 probes were run on `aarch64-macos` against the reference interpreter. 44 agree in exit code and stdout. The other 5 differ in exit code only (native 3, interpreter 0): `csr_satp_write`, `csr_sie_read`, `csr_stvec_write`, `csr_time` and `store_into_code`. Stdout is the same in all 49. Halt, exit-code, step-ceiling and infinite-loop behaviour agree.

With `T1_RUN_REQUIRE_NATIVE=1`, anything the native runtime cannot do is a refusal, never a silent emulator run. One image executes the same instruction count on x86-64, on aarch64 and in the browser through `yantra-wasm`.

## 6. The fixpoint, and how to check it

A self-hosting compiler has a fixpoint: compile the compiler with itself and you get the compiler back. Not an equivalent binary, but *the same bytes*.

```
Stage 1   the compiler's 21 sources, compiled by the interpreted compiler
Stage 2   Stage 1 running natively on RISC-V, compiling those same 21 sources
```

The v1.2 Stage 1 image is **1,146,370 octets**, and Stage 2 equals Stage 1, byte-identical. `tools/fixpoint.sh` runs Stage 1, Stage 2 and the byte comparison.

**v1.1.0, measured 2026-10-10 with no Rust.** The v1.1.0 Stage 1 is `sassembly-v1.1.0-stage1.elf`: 951,146 octets, sha256 `e0adbb0ff066d6bc2c024fd647c5e3b6c888c94068c58d5921e8ce8a89cd46c6`. Translated for a Linux x86-64 host and run natively, it compiled the repository's 21 sources (48,996 lines, packed by `tools/pack-corpus.sh`) and halted with `status: Some(1200)` (BUILT). The output was itself, byte-identical. To repeat it from a native package, with no Rust:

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

| release | fixpoint image size |
|---|---|
| v1.2 | 1,146,370 octets |
| v1.1.0 | 951,146 octets |
| v1.0.2 | 923,042 octets |
| v0.4.0 | 1,399,434 octets |

A separate result, not to be confused with the fixpoint: on 2026-09-18 the 21 sources were linked as 21 objects into one image of **1,373,231 octets**, which runs (`halt Finisher { value: 21845, status: Some(0) }`, 1,763 s). That is a different artifact, built on a different date. Neither number is a typo for the other.

## 7. Encodings checked against GNU binutils

[`spec/conformance-t0.tsv`](../spec/conformance-t0.tsv) is generated against `riscv64-elf-as`, and the generator **returns non-zero without writing the file** if the assembler rejects a case. So every row in it is one that GNU binutils agreed to. All 62 float rows are driven through the compiler's own encoder:

```
METRIC t1_float_oracle_cases 432   families 62   refused 0   disagreements 0
```

`flw`/`fld`/`fsw`/`fsd` have 28 cases each, and the four fused-multiply forms have 6 per width.

## 8. Floats checked on two machines

[`oracle/float-oracle.sas`](../oracle/float-oracle.sas) is a Sassembly program that is its own oracle. Each of its six checks computes a result, moves the **bit pattern** into an integer register with `प्लवसंचारः`, and branches on an integer compare. So the verdict never rests on a float comparison: a wrong `fadd.d` cannot be hidden by an equally wrong `feq.d`.

```sh
tools/check-float-oracle.sh
```

```console
ok  float arithmetic agrees on two machines — yantra and qemu-system-riscv64
    yantra: halt 0x5555 in 34 executed instructions
    qemu:   exit 0 (the program's own finisher write decides)
```

`1.0 + 2.0 == 3.0` exactly · `2.0 × 3.0 == 6.0` · `6.0 − 3.0 == 3.0` · `√4.0 == 2.0` · and `प्लवसमम्` answering १ on equal operands **and ० on unequal**, so the fifth check cannot pass vacuously.

The script needs `qemu-system-riscv64`. Without it the script exits 77 (`CANNOT RUN`) rather than passing, because running only `yantra` would be this repository agreeing with itself.

## 9. The self-check suite

```sh
tools/selfcheck/build.sh && tools/selfcheck/run.sh     # native .t1 self-check suite
tools/selfcheck/build-refuse.sh                        # build refusals
```

**Measured 2026-10-10, natively, on a Linux x86-64 host:** 80 programs equal to `tools/selfcheck/expected.tsv`, and 23 build refusals equal to `tools/selfcheck/refuse/expected.tsv`, in 3.8 to 9.4 s wall on a loaded host (three runs). By `run.sh`'s default, three of the programs (`float_ieee`, `file_read` and `file_roundtrip`) run under the pinned `yantra-run`; the other 77 run natively. `tools/selfcheck/BUDGET.md` sets the budget.

The Rust test suite was last measured for v1.0.2: 2,475 passed, 0 failed, 127 ignored. The Rust suite is removed from this tree in v1.2.

## 10. Limits

[LIMITS.md](../LIMITS.md) keeps only verified results, with the command to repeat each check. This table is a summary of it.

| capability | available today | native or interpreter |
|---|---|---|
| **open and read a named file** | yes, inside a granted root (see [section 3](#3-file-access-grants)) | native and `yantra-run` |
| **write a file** | yes, the same root and the same refusals | native and `yantra-run` |
| **append, delete or list files** | no: the only file builtins are read and write | — |
| **command-line arguments** | yes; the program's path is argument 0 | native and `yantra-run` |
| **environment variables, stdin, spawning a process** | no builtin | — |
| **clock** | only as a value delivered at a wait and recorded in an event log; there is no sleep | recording native and `yantra-run`; replay `yantra-run` only |
| **threads** | cooperative only (1 to 64): the host switches threads at waits and never preempts | `yantra-run` only; a native package refuses a threaded image by name |
| **floating point, vectors** | 64-bit F and D: yes. Vectors (the e64 subset): interpreter only | floats native; vectors `yantra-run` |
| **sockets** | one loopback TCP client (`--listen`), served at waits; the log replays without a network | `yantra-run` only |
| **network frames, UDP, DNS** | a frames-only device and a `.t1` stack in `spec/net/` (Ethernet, ARP, IPv4, ICMP echo, UDP, a DNS client); not re-verified for v1.2 | `yantra-run` only |
| **outbound TCP, TLS, HTTP, IPv6, DHCP** | no | — |
| **entropy source** | no hardware source; a pool file `.entropy` in the granted root, drawn through the library | native and `yantra-run` |
| **Windows** | no build in v1.2.1 | — |
| **standard library** | `lib.t1` is fifteen lines of comments and declares no module, so nothing can import it | — |

Also from [LIMITS.md](../LIMITS.md) for v1.2: atomics, vectors, threads, event replay, SMP and most CSR and SBI calls have no native route. No interpreter is shipped, so `tools/t1-run.sh` refuses such a run (exit 1). The default guest memory is 20 MiB, and the compiler works in a 512 MiB record region. The wasm32 target supports the integer subset only.

What the clock, thread and socket windows do is set out in [NETWORKING.md](../NETWORKING.md), with host setup in [networking-host-setup.md](networking-host-setup.md). The earlier question of how a program that could not wait would use a network is kept as history in [WHY-NO-NETWORKING.md](../WHY-NO-NETWORKING.md) (ADR-0040).

---

[Guides](README.md) · [README](../README.md) · [Full reference](reference.md)
