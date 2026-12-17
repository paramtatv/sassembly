// Hand-written glue for compiling .t1 in a browser tab with the release's Stage 1 compiler.
//
// THE COMPILER IS THE RELEASE'S OWN IMAGE. `sassembly-v1.2.2-stage1.elf` (sha256 44a90a0b…5d25,
// the same image the v1.2.2 packages were translated from) is turned into a wasm32 module by the
// package's own translator (`lib/translator.native`, target code 1032 — see web/build-t1-wasm.sh).
// The module runs the compiler's RV64 code directly; this file only feeds it and reads it back,
// doing exactly what `bin/sassembly-build` does around `lib/stage1.native`:
//
//   * the sources are packed `name NUL text NUL` each, the name being the first line's
//     `मण्डलम् NAME` (else the file stem);
//   * the entry is `MODULE ROUTINE` (default: the first module, routine `मुख्यम्`), handed to the
//     compiler as the input NAME `MODULE NUL ROUTINE` — the form yantra-run builds from
//     YANTRA_INPUT_ENTRY;
//   * RAM is 2684354560 octets (YANTRA_RAM's default) and the step ceiling 10^13, as pinned there;
//   * any halt but `Finisher … status: Some(1200)` (BUILT) is a refusal and no image is written;
//     on 1200 the image is cut out of the compiler's output from the first `\x7fELF` to one octet
//     before the end, as the script's `head -c | tail -c` does.
//
// The module's imports are three functions (write, finish, deadline) that this file supplies; it
// has no access to anything else. No network, no files, no clock beyond the optional deadline.

// The input-channel tags the compiler image declares (little-endian "SASINPUT", "SASNAME", "SASTRACE").
// The host writes a pointer into the word after each tag, as yantra-run does at load.
const TAG = { input: 0x5455504e49534153n, name: 0x454d414e49534153n, trace: 0x4543415254534153n };
export const STAGE1_RAM = 2684354560;            // bin/sassembly-build: YANTRA_RAM default
export const STAGE1_STEPS = 10_000_000_000_000n; // bin/sassembly-build: YANTRA_STEPS pinned
export const BUILT = 1200;                       // the compiler's "image written" status
export const DEFAULT_ROUTINE = 'मुख्यम्';
const MODULE_WORD = 'मण्डलम्';
const enc = new TextEncoder();

// Compile the 25 MB module once; every build gets a FRESH instance, because the compiler's
// registers and runtime state live in wasm globals that are not reset between runs.
export async function loadStage1(source) {
  if (source instanceof WebAssembly.Module) return source;
  if (typeof Response !== 'undefined' && source instanceof Response) {
    if (WebAssembly.compileStreaming && (source.headers.get('content-type') || '').startsWith('application/wasm')) {
      return WebAssembly.compileStreaming(source);
    }
    source = await source.arrayBuffer();
  }
  return WebAssembly.compile(source);
}

// The module name bin/sassembly-build gives a source: `awk '$1=="मण्डलम्" && NF>1 {print $2; exit}'`
// over the FIRST line only, else the file stem.
export function moduleName(text, file = 'program.t1') {
  const first = text.split('\n', 1)[0];
  const f = first.split(/[ \t\r\f\v]+/).filter((w) => w !== '');
  if (f.length > 1 && f[0] === MODULE_WORD) return f[1];
  const stem = file.replace(/^.*\//, '');
  return stem.endsWith('.t1') ? stem.slice(0, -3) : stem;
}

// sources: [{ file, text }] in command-line order. Returns { blob, modules }.
export function pack(sources) {
  const parts = [], modules = [];
  for (const s of sources) {
    const name = moduleName(s.text, s.file);
    modules.push(name);
    parts.push(enc.encode(name), Uint8Array.of(0), enc.encode(s.text), Uint8Array.of(0));
  }
  const blob = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let o = 0;
  for (const p of parts) { blob.set(p, o); o += p.length; }
  return { blob, modules };
}

// yantra-run's rules for YANTRA_INPUT_ENTRY: exactly one ASCII space, both halves non-empty and
// without whitespace, at most 4096 octets. Returns the name octets `MODULE NUL ROUTINE` or throws.
export function entryName(mod, rtn) {
  const raw = enc.encode(mod + ' ' + rtn);
  if (raw.length > 4096) throw new Error(`the entry is ${raw.length} octets, over the 4096 limit`);
  if (!mod || !rtn || /\s/u.test(mod) || /\s/u.test(rtn)) {
    throw new Error(`the entry "${mod} ${rtn}" is malformed — it must be "<module> <routine>": exactly one space, both halves non-empty`);
  }
  const out = raw.slice();
  out[enc.encode(mod).length] = 0;
  return out;
}

const u64 = (v) => BigInt.asUintN(64, BigInt(v));

// The halt line in yantra-run's words, for the kinds a compile can end in.
function haltLine(x, kind) {
  const v = u64(x.h_val.value), pc = u64(x.h_pc.value), addr = u64(x.h_addr.value);
  switch (kind) {
    case 1: {
      const lo = v & 0xffffn;
      const status = lo === 0x5555n ? 0n : lo === 0x3333n ? v >> 16n : null;
      return { line: `halt: Finisher { value: ${v}, status: ${status === null ? 'None' : `Some(${status})`} }`, status };
    }
    case 9: return { line: `halt: StepLimit { pc: ${pc} }`, status: null };
    case 3: case 5: return { line: `halt: BeyondRam { pc: ${pc}, addr: ${addr}, ram: ${STAGE1_RAM} }`, status: null };
    case 2: case 4: return { line: `halt: BadAccess { pc: ${pc}, addr: ${addr} }`, status: null };
    case 10: return { line: 'stopped at the deadline', status: null };
    default: return { line: `the compiler stopped with halt kind ${kind} at pc ${pc}`, status: null };
  }
}

// A refusal record in the compiler's output: magic e6 e7 ea 04, the line (u32 LE at +11), an octet
// offset (u32 LE at +15), the module (u32 length at +19, then UTF-8) and the message (u32 length, UTF-8).
export function decodeRefusal(sink) {
  for (let i = 0; i + 23 <= sink.length; i++) {
    if (sink[i] !== 0xe6 || sink[i + 1] !== 0xe7 || sink[i + 2] !== 0xea || sink[i + 3] !== 0x04) continue;
    const dv = new DataView(sink.buffer, sink.byteOffset, sink.byteLength);
    const line = dv.getUint32(i + 11, true), offset = dv.getUint32(i + 15, true);
    const ml = dv.getUint32(i + 19, true);
    if (i + 23 + ml + 4 > sink.length) return null;
    const dec = new TextDecoder();
    const module = dec.decode(sink.subarray(i + 23, i + 23 + ml));
    const gl = dv.getUint32(i + 23 + ml, true);
    const message = dec.decode(sink.subarray(i + 27 + ml, Math.min(sink.length, i + 27 + ml + gl)));
    return { module, line, offset, message };
  }
  return null;
}

// The tag's linear-memory address when it occurs exactly once in the image, -1 when never, -2 when twice.
// The search is over a view of the image only: the memory behind it is gigabytes of zeros.
function tagSlot(u8, dv, lo, hi, tag) {
  const img = u8.subarray(lo, hi);
  let at = -1;
  for (let o = img.indexOf(0x53); o !== -1 && o + 8 <= img.length; o = img.indexOf(0x53, o + 1)) {
    if (dv.getBigUint64(lo + o, true) === tag) { if (at !== -1) return -2; at = lo + o; }
  }
  return at;
}

// One build. sources: [{ file, text }]; entry: { module, routine } or null for the default.
// Returns { ok, elf, entry, status, halt, steps, ms, sink, refusal, error }.
export async function buildT1(mod, sources, { entry = null, onPhase = () => {} } = {}) {
  const { blob, modules } = pack(sources);
  const em = entry?.module || modules[0], er = entry?.routine || DEFAULT_ROUTINE;
  const name = entryName(em, er);
  const chunks = [];
  const t0 = performance.now();
  let mem = null;
  const { exports: x } = await WebAssembly.instantiate(mod, { env: {
    write: (fd, ptr, len) => { if (fd === 1) chunks.push(new Uint8Array(mem.buffer, ptr, len).slice()); },
    finish: () => {},
    deadline: () => 0,
  } });
  mem = x.memory;
  onPhase('place');
  // Place the input and its name above RAM, each preceded by its length word, 16-aligned — the
  // layout the translated runtime reads — and point the tag words at them.
  const ramoff = x.ram_off.value, base = u64(x.guest_base.value), imgLen = Number(x.image_len.value);
  let top = STAGE1_RAM;
  const at = (len) => { const s = Math.ceil((top + 8) / 16) * 16; top = s + len; return s; };
  const sIn = at(blob.length), sName = at(name.length);
  const need = ramoff + top;
  if (need > 2 ** 32) throw new Error('the compiler needs more than the 4 GiB a wasm32 memory holds');
  const have = x.memory.buffer.byteLength;
  if (need > have) {
    try { x.memory.grow(Math.ceil((need - have) / 65536)); }
    catch (e) { throw new Error(`this browser would not give the compiler its ${(need / 2 ** 30).toFixed(2)} GiB memory (${e.message})`); }
  }
  const u8 = new Uint8Array(x.memory.buffer), dv = new DataView(x.memory.buffer);
  const slots = {};
  for (const k of ['input', 'name', 'trace']) {
    slots[k] = tagSlot(u8, dv, ramoff, ramoff + imgLen, TAG[k]);
    if (slots[k] < 0) throw new Error('the compiler module lacks an input tag, or has one twice');
  }
  for (const [s, b] of [[sIn, blob], [sName, name]]) {
    dv.setBigUint64(ramoff + s - 8, BigInt(b.length), true);
    u8.set(b, ramoff + s);
  }
  dv.setBigUint64(slots.input + 8, base + BigInt(sIn), true);
  dv.setBigUint64(slots.name + 8, base + BigInt(sName), true);
  dv.setBigUint64(slots.trace + 8, 0n, true);
  if (x.setup(BigInt(STAGE1_RAM), BigInt(top)) !== 0) throw new Error('the compiler module could not map its RAM');
  onPhase('run');
  const kind = x.run(STAGE1_STEPS);
  const steps = Number(STAGE1_STEPS - x.left());
  const ms = performance.now() - t0;
  const n = chunks.reduce((a, c) => a + c.length, 0), sink = new Uint8Array(n);
  for (let i = 0, o = 0; i < chunks.length; o += chunks[i++].length) sink.set(chunks[i], o);
  const h = haltLine(x, kind);
  const res = { entry: `${em} ${er}`, status: h.status, halt: h.line, steps, ms, sink, ok: false, elf: null, refusal: null, error: null };
  if (h.status !== BigInt(BUILT)) {
    res.refusal = decodeRefusal(sink);
    res.error = `Stage 1 halted with status ${h.status === null ? 'NONE' : h.status}, not ${BUILT} (BUILT) - no image written`;
    return res;
  }
  let off = -1;
  for (let i = 0; i + 4 <= sink.length; i++) {
    if (sink[i] === 0x7f && sink[i + 1] === 0x45 && sink[i + 2] === 0x4c && sink[i + 3] === 0x46) { off = i; break; }
  }
  if (off < 0) { res.error = 'the sink holds no ELF'; return res; }
  res.elf = sink.slice(off, sink.length - 1);
  if (res.elf.length < 4 || res.elf[0] !== 0x7f) { res.error = 'the cut-out is not an ELF'; res.elf = null; return res; }
  res.ok = true;
  return res;
}

// ॥ RUNNING THE IMAGE ॥ The page runs a built image in the yantra wasm (web/yantra.mjs `run`) with what
// `bin/sassembly-run` uses when nothing is set: 20 MiB of guest RAM and a step ceiling of 1,000,000.
export const RUN_RAM = 20 * 1024 * 1024;
export const RUN_STEPS = 1_000_000;

// yantra's halt prose, in yantra-run's `halt:` words where the prose names the event exactly
// (the finisher's value; the step ceiling's pc); otherwise the prose itself. `status` is the
// program's exit status as sassembly-run returns it: 0 only for `Finisher … status: Some(0)`, else 1.
export function runHalt(r) {
  let m = /wrote 0x([0-9a-f]+) to the finisher/.exec(r.halt);
  if (m) {
    const v = BigInt('0x' + m[1]), lo = v & 0xffffn;
    const s = lo === 0x5555n ? 0n : lo === 0x3333n ? v >> 16n : null;
    return { line: `halt: Finisher { value: ${v}, status: ${s === null ? 'None' : `Some(${s})`} }`, exit: s === 0n ? 0 : 1, status: s };
  }
  m = /ran out of instruction budget at 0x([0-9a-f]+)/.exec(r.halt);
  if (m) return { line: `halt: StepLimit { pc: ${BigInt('0x' + m[1])} }`, exit: 1, status: null };
  return { line: r.halt, exit: 1, status: null };
}
