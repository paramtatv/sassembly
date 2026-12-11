"""Render the README and docs illustrations (assets/readme/*.png) with headless Chrome.
Figures are Sassembly v1.2.1 (README "At a glance", measured 2026-10-10).
Run: python3 tools/readme/render.py   (needs Google Chrome; fonts from Sassembly's thumbnails set or system fallbacks)."""
import html, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "readme")
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
FONTS = os.environ.get("KOSHA_FONTS", "/Users/Prabhat.KS/SassemblyDemos/thumbnails/assets/fonts/")
e = html.escape

BASE = f"""@font-face{{font-family:Sp;font-weight:800;src:url(file://{FONTS}Spectral-ExtraBold.ttf)}}
@font-face{{font-family:Sp;font-weight:500;src:url(file://{FONTS}Spectral-Medium.ttf)}}
@font-face{{font-family:Ti;src:url(file://{FONTS}TiroDevanagariSanskrit-Regular.ttf)}}
*{{margin:0;box-sizing:border-box}}
body{{overflow:hidden;position:relative;background:radial-gradient(ellipse 80% 75% at 50% 40%,#211c16 0%,#0e0c0a 75%);color:#f4efe6;font-family:-apple-system,'Helvetica Neue',Ti,sans-serif}}
.k{{position:absolute;width:40px;height:40px;border:0 solid #5a5248}}
.k1{{left:24px;top:24px;border-left-width:3px;border-top-width:3px}}.k2{{right:24px;top:24px;border-right-width:3px;border-top-width:3px}}
.k3{{left:24px;bottom:24px;border-left-width:3px;border-bottom-width:3px}}.k4{{right:24px;bottom:24px;border-right-width:3px;border-bottom-width:3px}}
.mono{{font-family:Menlo,'JetBrains Mono',monospace}}
.kick{{font:600 24px Menlo,monospace;letter-spacing:6px;color:#ff6a3d}}
.h{{font:800 76px Sp,Ti,serif;line-height:1.05}}.h i{{color:#ff6a3d}}
.sub{{font:500 34px Sp,Ti,serif;color:#cfc6b8;line-height:1.35}}
.chip{{display:inline-block;border:2px solid #5a5248;border-radius:40px;padding:10px 24px;font:600 24px Menlo,monospace;color:#e8dfd0;margin:0 12px 12px 0;background:rgba(14,12,10,.6)}}
.chip b{{color:#ff6a3d;font-weight:600}}
.tile{{border:2px solid #3f3931;border-radius:22px;background:rgba(20,18,15,.85);padding:30px 32px}}
.tile .n{{font:600 22px Menlo,monospace;color:#ff6a3d;letter-spacing:3px}}
.tile .t{{font:800 40px Sp,Ti,serif;margin:10px 0 10px}}
.tile .d{{font:500 26px -apple-system,Ti,sans-serif;color:#cfc6b8;line-height:1.35}}
.tile code{{font:22px Menlo,monospace;color:#ffb08f}}
.box{{border:3px solid #5a5248;border-radius:16px;padding:18px 22px;text-align:center;background:rgba(20,18,15,.9);font:600 28px -apple-system,Ti,sans-serif}}
.box small{{display:block;font:400 21px Menlo,monospace;color:#a39a8b;margin-top:6px}}
.box.o{{border-color:#ff6a3d}}.box.g{{border-color:#5fb98a}}.box.b{{border-color:#6c9cf0}}.box.y{{border-color:#e0b43a}}
.ar{{font:700 44px sans-serif;color:#8c8475;text-align:center}}
.dev{{font-family:Ti}}
"""
CORNERS = '<div class="k k1"></div><div class="k k2"></div><div class="k k3"></div><div class="k k4"></div>'


def shot(name, w, h, body, css=""):
    p = os.path.join(OUT, f"_{name}.html")
    open(p, "w").write(f'<!doctype html><meta charset="utf-8"><style>{BASE}body{{width:{w}px;height:{h}px}}{css}</style>{CORNERS}{body}')
    png = os.path.join(OUT, f"{name}.png")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--window-size={w},{h}",
                    "--virtual-time-budget=2000", f"--screenshot={png}", "file://" + p], capture_output=True, timeout=90)
    os.remove(p)
    print(png)



def hero():
    body = """<div style="position:absolute;left:90px;top:92px;width:960px">
<div class="kick">SASSEMBLY v1.2.1 · <span class="dev" style="letter-spacing:2px">संस्कृतयन्त्रम्</span></div>
<div class="h" style="font-size:84px;margin-top:16px">A compiler that <i>compiles itself</i></div>
<div class="sub" style="margin-top:16px">Written in a language with no English in it, with operand roles marked by kāraka sigils, targeting bare-metal RISC-V.</div>
<div style="margin-top:30px"><span class="chip"><b>Stage 2 == Stage 1</b> byte for byte</span><span class="chip">RISC-V RV64 · no LLVM</span><span class="chip"><b>3</b> native targets</span><span class="chip">browser playground</span></div>
</div>
<div style="position:absolute;right:80px;top:110px;width:400px"><div class="tile" style="padding:24px"><div class="n">शृङ्खला.t1</div>
<div class="dev" style="font-size:26px;line-height:1.55;margin-top:12px;color:#e8dfd0"><span style="color:#ff8a5c">मण्डलम्</span> शृङ्खला ॥<br><span style="color:#ff8a5c">आयातः</span> अष्टक ।<br>…<br><span style="color:#ff8a5c">यावत्</span> क्रमः न्यूनम् …<br>&nbsp;&nbsp;क्रमः <span style="color:#ff8a5c">भवति</span> क्रमः योगः १ ।<br><span style="color:#ff8a5c">इति</span></div>
<div class="mono" style="margin-top:14px;font-size:22px;color:#a39a8b">→ <span class="dev" style="color:#f4efe6">नमस्ते संसार</span></div></div></div>
<div class="mono" style="position:absolute;left:90px;bottom:52px;font-size:20px;color:#8c8475;letter-spacing:2px">AGPL-3.0-only · commercial licence available · paramtatv.github.io/sassembly</div>"""
    shot("hero", 1600, 680, body)


def features():
    T = [("01", "AI-native", "Every operand carries its role in a kāraka sigil. A statement reads the same to a person, a parser and a model."),
         ("02", "Safe by default", "A bad access halts with a named refusal: <code>0x355</code> read, <code>0x35b</code> aliasing, <code>0x35c</code> overflow, <code>0x35d</code> write."),
         ("03", "Self-hosting", "The compiler is written in Sassembly and reproduces itself byte for byte: Stage 2 == Stage 1."),
         ("04", "Native packages", "Linux x86-64, macOS Apple silicon and Intel. No Rust, no emulator: only <code>sh awk od grep sha256sum</code>."),
         ("05", "Runs in a browser", "A playground of about 612 KB of wasm. No server, nothing to install."),
         ("06", "No English inside", "Keywords, names and comments are Sanskrit. The source reads in Devanagari from top to bottom.")]
    tiles = "".join(f'<div class="tile"><div class="n">{n}</div><div class="t">{t}</div><div class="d">{d}</div></div>' for n, t, d in T)
    body = f'<div style="position:absolute;left:70px;top:60px" class="kick">WHY SASSEMBLY</div><div style="position:absolute;left:70px;right:70px;top:110px;display:grid;grid-template-columns:repeat(3,1fr);gap:26px">{tiles}</div>'
    shot("features", 1600, 800, body)


def pipeline():
    body = """<div style="position:absolute;left:70px;top:56px" class="kick">HOW THE COMPILER PROVES ITSELF</div>
<div style="position:absolute;left:70px;right:70px;top:120px;display:flex;align-items:center;gap:18px">
<div class="box y" style="flex:1">Compiler source<small>written in Sassembly .t1</small></div><div class="ar">→</div>
<div class="box b" style="flex:1">Stage 1<small>stage1.elf builds it</small></div><div class="ar">→</div>
<div class="box o" style="flex:1">Stage 2<small>the compiler builds itself</small></div><div class="ar">=</div>
<div class="box g" style="flex:1.1">Byte-identical<small>1,146,370 octets (v1.2)</small></div></div>
<div style="position:absolute;left:70px;right:70px;top:330px;display:flex;align-items:center;gap:18px">
<div class="box" style="flex:1">Your .t1 program<small>sassembly-build</small></div><div class="ar">→</div>
<div class="box b" style="flex:1">RISC-V RV64 ELF<small>no LLVM, no external toolchain</small></div><div class="ar">→</div>
<div class="box o" style="flex:1.3">Native host code<small>x86-64 Linux · macOS arm64 · macOS x86-64</small></div></div>
<div class="mono" style="position:absolute;left:70px;bottom:56px;font-size:20px;color:#8c8475">Check it yourself: tools/fixpoint.sh · SHA256SUMS-v1.2.1 for every package</div>"""
    shot("pipeline", 1600, 560, body)


def karaka():
    rows = [("सार्वजनिक", "public"), ("वृत्तिः", "routine"), ("आदाय", "taking: the parameters follow"), ("ॱॱ", "the sigil that opens a type"),
            ("न६४", "a 64-bit unsigned number"), ("ददाति", "gives: the return type follows"), ("भवति", "becomes: assignment"),
            ("यावत्", "while"), ("आदि … इति", "begin … end"), ("।", "the danda: end of statement")]
    tbl = "".join(f'<div style="display:flex;border-bottom:1px solid #3a352e;padding:9px 0"><div class="dev" style="width:230px;font-size:32px;color:#ff8a5c">{e(a)}</div><div style="font:500 26px -apple-system,sans-serif;color:#e8dfd0;padding-top:4px">{e(b)}</div></div>' for a, b in rows)
    code = """<div class="dev" style="font-size:27px;line-height:1.6;color:#e8dfd0;white-space:pre">सार्वजनिक वृत्तिः शून्याष्टकयोजनम्
  आदाय संख्यानम् ॱॱ न६४ ददाति न६४ आदि
    चरः क्रमः ॱॱ न६४ भवति ० ।
    यावत् क्रमः न्यूनम् संख्यानम् आदि
        चरः लिखितम् ॱॱ न६४ भवति अष्टकयोजनम् ० ।
        क्रमः भवति क्रमः योगः १ ।
    इति
    प्रत्यागमनम् संख्यानम् ।
इति</div>"""
    body = (f'<div style="position:absolute;left:70px;top:56px" class="kick">ROLES, NOT POSITIONS · NO ENGLISH IN THE SOURCE</div>'
            f'<div class="tile" style="position:absolute;left:70px;top:110px;width:820px">{code}<div class="mono" style="font-size:20px;color:#a39a8b;margin-top:14px">from the compiler itself: ashtaka.t1</div></div>'
            f'<div style="position:absolute;left:930px;right:70px;top:110px">{tbl}</div>')
    shot("karaka", 1600, 800, body)


def banner(name, kick, title, sub, glyph):
    body = (f'<div style="position:absolute;left:90px;top:84px;width:1100px"><div class="kick">{e(kick)}</div><div class="h" style="margin-top:14px">{title}</div>'
            f'<div class="sub" style="margin-top:14px">{e(sub)}</div></div>'
            f'<div style="position:absolute;right:110px;top:70px;font:800 220px Sp,serif;color:#ff6a3d;text-shadow:0 0 40px rgba(255,106,61,.35)">{glyph}</div>')
    shot(name, 1600, 400, body)



if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    hero(); features(); pipeline(); karaka()
    banner("banner-start", "GUIDE · GETTING STARTED", "Your first <i>Sanskrit</i> program", "Install a native package, write .t1 and .sas, run it.", "॥")
    banner("banner-language", "GUIDE · LANGUAGE TOUR", "Every word <i>means</i> something", "Keywords, kāraka sigils, types, arrays, numbers.", "ॱॱ")
    banner("banner-safety", "GUIDE · SAFETY & VERIFICATION", "Refuse by <i>name</i>, prove by <i>bytes</i>", "Named refusals, replay, checked builds, the fixpoint.", "=")
    banner("banner-ai", "GUIDE · FOR AI AGENTS", "Code a model <i>can't misread</i>", "Roles instead of positions, named diagnostics, replay.", "≈")
