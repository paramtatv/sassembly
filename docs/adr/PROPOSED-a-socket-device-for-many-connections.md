# ADR (number to be assigned) — A socket device for many connections

**Status:** PROPOSED, 2026-12-09. Not accepted. No code has been written. Every name below is a placeholder for the owner to rule on, as in ADR-0047 D9.
**Writes code:** yes, if accepted: the native runtime (`runtime_sock`, `runtime_sock_a64` in `tools/native-spike/t1/anuvada.t1`), `tools/t1-run.sh`, the package's `bin/sassembly-run`, and whichever engine is ruled the reference (Q3). **Changes a frozen production:** no. No grammar change and no new builtin.
**Builds on:** W-371/W-373 (events, WAIT), W-375 (clock record), W-377 (the loopback socket). **Leaves unchanged:** W-377, octet for octet.
**Asked for by:** Pravaha (`paramtatv/pravah`), which needs to serve more than one client to be a server runtime.

## Why

W-377 serves one client, once, on the loopback, and exits. That was its stated scope (`NETWORKING.md` §5: "there is no multi-connection server in this release"). A program built on it cannot be a server:

1. **One connection.** The listener closes after the first accept. A second client is refused at connect.
2. **The program cannot close a connection.** CLOSE (`0x1000_011c`) is reserved. A server that must end a connection has to end the run.
3. **No time.** A socket run's records carry octets only. A program cannot time out an idle client or refill a rate limiter by the clock.
4. **A run cannot idle or run long.** A wait idle for 30 s is a refusal, and a session is capped at 64 MiB delivered.
5. **Every sent octet is a system call.** `SOCKET.md` §4: each TX store is one `sendto` of one octet, plus one append to the side file.

Point 5 was measured on 2026-12-09 (Apple M5 Max, `aarch64-macos`, Sassembly v1.2.1 package, a Pravaha application answering 5,000 sequential keep-alive requests from one `curl`, about 144 octets per response):

| Engine | Time for 5,000 requests |
|---|---|
| `yantra-run` (emulator) | 2.48 s |
| native image, W-377 by its environment contract | 3.97 s |

The native run was slower than the emulator. The program's own work was 63,000 instructions per request, which is small. I did not profile the system calls, so the cause is an inference from `SOCKET.md` §4, not a measurement.

## Decision

**D1. A second device. W-377 does not change.** The many-connections device has its own register window and its own log format. An image that uses W-377 and a log recorded from it mean exactly what they meant. The two devices are never live in one run.

**D2. No device without a flag and a tag.** Both are required; either alone is a refusal at load.
- The host flag (placeholder `--serve ADDR`) creates the listener.
- The image declares a tag word (placeholder `SASCONNS`) followed by two words, found by value as `SASEVENT` is:
  - `+8` the most connections the program will hold open at once, 1 to 4,096, written by the program's own declaration;
  - `+16` the time slot, written by the host at each wait (D6).
- The image must also declare `SASEVENT`. A threaded image is refused, as under W-377.

**D3. The register window.** Proposed at `0x1000_0120`, 32 octets, directly above W-377's. The owner's tree must confirm the range is free; it is not in the public tree's notes. Every access is four octets wide and aligned, checked before the register, as W-377 checks.

| Offset | Name | Access | Meaning |
|---|---|---|---|
| +0 | SELECT | store | make connection handle `h` the current one. A handle that is not open is refused. |
| +4 | NEXT | store `0` | pop the head of the current connection's receive queue into the RX latch |
| +8 | RX | load | the latch: `0x00..0xff` an octet, `0x100` EMPTY, `0x101` END (sticky), `0x102` UNREAD |
| +12 | TX | store | append the low octet to the current connection's outbox. Above `0xff` is refused. With no room it is refused (D5). |
| +16 | CLOSE | store `0` | close the current connection once its outbox has drained. The handle stops being valid at this store. |
| +20 | ROOM | load | octets of room left in the current connection's outbox |
| +24, +28 | — | any | reserved; refused by name |

NEXT, RX and TX keep W-377's meanings and values, applied to the current connection.

**D4. One event per wait.** A wait delivers exactly one event. The host writes it to the `SASEVENT` word:

`event word = kind << 56 | handle << 32 | count`

| Kind | Name | Handle | Count | Meaning |
|---|---|---|---|---|
| 1 | OPEN | the new handle | 0 | a client was accepted |
| 2 | DATA | the connection | 1..4096 | that many octets were appended to its receive queue |
| 3 | END | the connection | 0 | the peer closed its side; the queue latches END once read out |
| 4 | TIME | 0 | 0 | the wait's time limit passed with nothing else to deliver (D6) |
| 5 | STOP | 0 | 0 | the host was asked to stop (SIGTERM or SIGINT); delivered once |
| 6 | ROOM | the connection | room now | an outbox that had no room has drained to half or less |

Between two waits nothing in the device changes except by the program's own stores. So the instruction count stays a function of the program and the log, which is W-377's rule (`socket.rs:25-28`).

**D5. Sending is buffered and never blocks the program.**
- A TX store appends to that connection's outbox (proposed cap 256 KiB). It makes no system call.
- The host writes outboxes to their sockets at each wait, without blocking, and at exit.
- Room goes down at a TX store and up only at a wait. The amount returned at a wait is written to the log (D8), so ROOM is a function of the log too.
- A TX store with no room is a Device refusal. A program avoids it by reading ROOM, and waits for the ROOM event of that connection. One slow client therefore cannot stall the others, and cannot grow the host's memory without limit.
- A connection whose send fails is closed by the host; the program is told with an END event. This differs from W-377, where "the program is not told".

**D6. Time.**
- At every wait the host writes the time, in nanoseconds since the Unix epoch, to the time slot (`SASCONNS + 16`) and to the log. This is W-375's clock record, carried by this device's records.
- The value stored to WAIT is the time limit in milliseconds; `0` means no limit. The builtin's argument is "reserved and ignored" today (`nirvahana.rs:4565-4568`) and existing programs pass `०`, so they keep their meaning. If nothing else is ready when the limit passes, the event is TIME.

**D7. Handles.** A handle is an integer from 1 to the declared maximum. OPEN assigns the lowest free one. A handle is free again when the program has stored CLOSE for it and the host has finished with the socket. The log names the handle in every record and replay checks it, as ADR-0047 D8 checks `<handle>`.

**D8. The listener and the order of events.**
- The listener stays open for the whole run. While the declared maximum is open the host does not accept; new clients wait in the kernel's backlog.
- The host does not read from a connection whose receive queue (proposed 64 KiB) has less than 4,096 octets free. TCP's own flow control then holds the client.
- When several things are ready at one wait the host delivers one, in this order: STOP; then connections and the listener by round-robin, starting after the handle served last; then TIME. Any order would replay; round-robin is chosen so no connection is starved.
- There is no 30 s idle refusal and no session cap. A server idles, and it runs for a long time. The per-connection queue and outbox caps replace the session cap.

**D9. The log.** `--record-events LOG` writes it; `--events LOG` replays it with no network and no flag.

```
# yantra-conns v1 max=<N> rxq=65536 outbox=262144
t=<ns>                  the time written at this wait (always first in a wait's group)
f=<handle>:<octets>     room returned to that outbox at this wait (zero or more lines)
o=<handle>              OPEN
s=<handle>:<hex>        DATA
e=<handle>              END
k=                      TIME
x=                      STOP
```

Each wait writes one group: `t=`, any `f=` lines, then exactly one event line. The peer's address is not delivered to the program, so it is written as a comment line only. The report line at exit keeps W-377's shape with totals over all connections; the sent digest is over the stream of `(handle, octet)` pairs in TX-store order, so a replay reproduces it without a network.

**D10. What this device does not do.** No TLS, no HTTP and no protocol logic of any kind: those are `.t1`, as ADR-0047 D1 rules for the frames device. No outbound connections. No threads with it. No UDP.

**D11. The package's runner accepts the socket flags.** `bin/sassembly-run` refuses every flag (`tools/release-native/sassembly-run` line 16), yet the native runtime inside the v1.2.1 package already serves W-377 when `YANTRA_LISTEN`, `YANTRA_RECORD_EVENTS` and `YANTRA_SOCK_SENT` are set. That was checked on 2026-12-09 on `aarch64-macos`: a translated image run directly with those three variables accepted a client and answered it, and wrote a log in yantra's format. `sassembly-run` should map `--record-events LOG --listen ADDR` (and this ADR's flag) to that contract, as `tools/t1-run.sh` does, including the digest substitution in the report line. This part can ship without the rest.

## Questions for the owner

Ruled by the owner on 2026-12-09: **Q1** the loopback by default, any other address only with a second, explicit flag. **Q2** a live run may go without a log and says so in its first line; recording and exact replay stay available. **Q3** the native runtime is the first implementation, and the reference is a probe set with recorded transcripts. Q4 (names) and Q5 (caps) are open.

- **Q1. Addresses other than the loopback.** W-377 refuses them before any bind ("this device serves the loopback only"). A server runtime needs to listen on other addresses. Proposed: this device binds the loopback by default and any other address only with a second, explicit flag. The alternative is to keep the loopback rule and require a host-side proxy in front.
- **Q2. Running without a log.** W-377 accepts `--listen` only right after `--record-events`. A server that runs for weeks cannot log every octet it receives. Proposed: this device may run live with no log, and says so in its first line; recording stays available and replay stays exact. The alternative is to keep the log mandatory and add rotation.
- **Q3. The reference engine.** W-377's reference is `crates/yantra/src/socket.rs`, and the native runtime must print what it prints. The Rust is no longer in the v1.2 tree. Either the Rust `yantra-run` gains this device first and stays the reference, or the native runtime is the first implementation and the reference is a probe set with recorded transcripts.
- **Q4. Names.** The flag, the tag, the registers, the refusals and their Sanskrit names.
- **Q5. Caps.** 4,096 connections, 64 KiB receive queue, 256 KiB outbox, 4,096 octets per DATA record. All are proposals.

## Consequences

- A `.t1` program can hold many connections open and serve them from one loop. This is a single-threaded reactor, the same shape as Node.js's event loop.
- The reactor uses one core. More cores need a later ADR; the cheapest route is several processes sharing a port (`SO_REUSEPORT`), which this design does not prevent.
- Octets still cross the device one store or load at a time. That costs a slow-path call per octet natively, not a system call. A bulk transfer register is a possible later addition; it is left out to keep this device small.
- Per-connection state is the program's job. Pravaha's framework (`src/seva.t1`) keeps one request buffer today and would keep one per handle.
- TLS, HTTP/2 and outbound clients are separate work above or beside this device.

## What would show this wrong

- A replay that retires a different number of instructions from the live run that wrote its log. That would mean something in the device changed between waits.
- A program that cannot avoid the TX refusal by reading ROOM. That would mean room changed in a way the program could not see.
- A workload where delivering one event per wait dominates the run time. Then the wait would need to deliver several events, which changes D4.
- Evidence that the per-octet system call is not what made the native W-377 run slower than the emulator. Then D5's main performance argument is unproven, though its fairness argument stands.

## What was tested

Nothing in this ADR is implemented. The facts it rests on were checked as follows.

- Run on 2026-12-09, `aarch64-macos`, v1.2.1 package: the W-377 device natively through the environment contract (D11); the 5,000-request comparison in "Why"; that an event record in a socket run carries no time (a probe program printed the wait's result and the event slot).
- Seen on 2026-12-09, same host, and not explained: a native W-377 run that exits with request octets still unread (a server that answers `431`, `413` or `501` and ends) sometimes leaves the client's connection open. The client has the whole response, the server process is gone, and the client's socket stays ESTABLISHED until the client gives up. It happened in roughly half of the runs of Pravaha's test suite, which has three such cases, and in 1 of 12 runs of the oversized-header case alone. `yantra-run` did not show it in 12 runs. Later the same day it did not recur: 0 of 14 native runs of the suite and 0 of 300 runs of the `501` case alone, same host and binaries. Two of the suite's three cases (`413`, `501`) send headers only, so "request octets still unread" does not describe them and is not established as the cause. Pravaha's suite now prints the processes and loopback sockets it finds when a close does not arrive within 10 s. Until it is seen again with that evidence, treat it as an unexplained observation and not as a confirmed W-377 defect. It is separate from this proposal; a CLOSE register (D3) would give a program a way to end a connection in order.
- Read, not run: `NETWORKING.md`, `LIMITS.md`, `tools/native-spike/SOCKET.md`, `tools/native-spike/NET.md`, ADR-0047.
- Not read: `crates/yantra/src/socket.rs` and `yantra-run.rs`, which are not in the v1.2 tree. Line references to them above are quoted from the documents that cite them.
