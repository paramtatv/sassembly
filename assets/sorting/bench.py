#!/usr/bin/env python3
"""Sorting benchmark: Sassembly (.t1, native package v1.2.1) against C, Rust and Python.

Needs: sassembly-build and sassembly-run on PATH (the v1.2.1 native package), cc, rustc, python3.
Run from the folder holding क्रमणम्.t1, sorts.c, sorts.rs and sorts.py:   python3 bench.py
Writes bench-raw.json. Every program prints "<sorted 0/1> <checksum>"; the checksums must agree.

Sassembly is timed by running the translated native image directly (sassembly-run translates once and
caches it under ~/.cache/sassembly-native), with YANTRA_STEPS raised: the wrapper's default step limit
is 1,000,000 instructions. The one-time translation is not counted.
"""
import hashlib, json, os, shutil, statistics, subprocess, time

D = "०१२३४५६७८९"
dev = lambda n: "".join(D[int(c)] for c in str(n))
CFG = [(0, 5000), (1, 5000), (2, 5000), (3, 5000), (0, 200000), (4, 200000), (5, 200000), (6, 200000)]
ENV = dict(os.environ, YANTRA_STEPS="10000000000000")
SRC = open("क्रमणम्.t1").read()


def find_lib():
    """The package's lib/ folder. Set SASSEMBLY_HOME to the unpacked package, or have sassembly-run on PATH
    (a symlink to the package, or a one-line wrapper that execs it)."""
    if os.environ.get("SASSEMBLY_HOME"):
        return os.path.join(os.environ["SASSEMBLY_HOME"], "lib")
    run = os.path.realpath(shutil.which("sassembly-run"))
    lib = os.path.join(os.path.dirname(os.path.dirname(run)), "lib")
    if not os.path.exists(os.path.join(lib, "translator.native")):
        for word in open(run).read().split():
            if word.strip('"').endswith("/bin/sassembly-run"):
                lib = os.path.join(os.path.dirname(os.path.dirname(word.strip('"'))), "lib")
    return lib


LIB = find_lib()


def sha(b):
    return hashlib.sha256(b).hexdigest()


def native_image(elf):
    """The path sassembly-run caches the translated image at (see bin/sassembly-run)."""
    subprocess.run(["sassembly-run", elf], capture_output=True)
    tr = sha(open(os.path.join(LIB, "translator.native"), "rb").read())[:16]
    p = os.path.join(os.path.expanduser("~/.cache/sassembly-native"), sha(open(elf, "rb").read()),
                     f"{tr}-{sha(elf.encode())[:16]}", "image.native")
    assert os.access(p, os.X_OK), p
    return p


def build():
    os.makedirs("build", exist_ok=True)
    subprocess.run(["cc", "-O2", "-o", "build/sorts_c", "sorts.c"], check=True)
    subprocess.run(["rustc", "-O", "-o", "build/sorts_rs", "sorts.rs"], check=True)
    nat = {}
    for a, n in CFG:
        t1, elf = f"build/run-{a}-{n}.t1", f"build/run-{a}-{n}.elf"
        open(t1, "w").write(SRC + f"\nसार्वजनिक वृत्तिः मुख्यम् ददाति न६४ आदि\n    चरः र ॱॱ न६४ भवति चालनम् {dev(a)} {dev(n)} ।\n    प्रत्यागमनम् ० ।\nइति\n")
        subprocess.run(["sassembly-build", "--entry", "क्रमणम्", "मुख्यम्", "-o", elf, t1], check=True, capture_output=True)
        nat[(a, n)] = native_image(elf)
    return nat


def run(cmd):
    t = time.perf_counter()
    r = subprocess.run(cmd, capture_output=True, text=True, env=ENV, errors="replace")
    dt = time.perf_counter() - t
    return dt, next(l for l in (r.stdout + r.stderr).splitlines() if l[:1] in "01" and " " in l)


def main():
    nat = build()
    res = {}
    for a, n in CFG:
        row = {}
        for lang, cmd in (("sassembly", [nat[(a, n)]]), ("c", ["build/sorts_c", str(a), str(n)]),
                          ("rust", ["build/sorts_rs", str(a), str(n)]), ("python", ["python3", "sorts.py", str(a), str(n)])):
            reps = 3 if lang == "python" and a in (1, 2, 3) else 5
            ts, outs = [], set()
            for _ in range(reps):
                dt, o = run(cmd)
                ts.append(dt)
                outs.add(o)
            row[lang] = {"median_s": statistics.median(ts), "runs": ts, "out": sorted(outs)}
        assert len({o for v in row.values() for o in v["out"]}) == 1, row  # same checksum everywhere
        res[f"{a}-{n}"] = row
        print(a, n, {k: round(v["median_s"] * 1000, 1) for k, v in row.items()}, row["c"]["out"][0], flush=True)
    json.dump(res, open("bench-raw.json", "w"), indent=1)


if __name__ == "__main__":
    main()
