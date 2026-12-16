#!/usr/bin/env python3
"""Produz um episódio completo a partir de um módulo de episódio (episodes/epXXX.py).
Gera: narração (edge-tts), legendas sincronizadas por palavra, gráficos animados com dados
reais do Banco Central, trilha original sintetizada, vídeo final, thumbnail e SRT.

Uso: python3 tools/produce.py ep001 [long|short1|short2 ...]
Requer: ffmpeg, edge-tts, matplotlib, pillow; acesso a api.bcb.gov.br e speech.platform.bing.com.
"""
import asyncio, importlib, json, os, re, subprocess, sys, shutil
from pathlib import Path
import numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import font_manager as fm
import edge_tts

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
BG, FG, GREEN, AMBER, RED, GRAY = "#0E1116", "#F2F4F7", "#2ECC71", "#F5B041", "#FF5A4F", "#8B95A5"
for f in Path("/usr/share/fonts/opentype/inter").glob("Inter-*.otf"): fm.fontManager.addfont(str(f))
plt.rcParams["font.family"] = "Inter"

def sh(cmd, **k):
    r = subprocess.run(cmd, capture_output=True, text=True, **k)
    if r.returncode: sys.exit("ERRO: " + " ".join(map(str, cmd))[:300] + "\n" + r.stderr[-1500:])
    return r.stdout
def dur(p): return float(sh(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",str(p)]).strip())
def brl(v): return "R$ " + f"{v:,.0f}".replace(",", ".")

# ---------- TTS + legendas ----------
async def tts(text, out, voice, rate, pitch):
    proxy = os.environ.get("HTTPS_PROXY")
    com = edge_tts.Communicate(text, voice, rate=rate, pitch=pitch, boundary="WordBoundary", proxy=proxy)
    words = []
    with open(out, "wb") as f:
        async for ch in com.stream():
            if ch["type"] == "audio": f.write(ch["data"])
            elif ch["type"] == "WordBoundary":
                words.append((ch["offset"]/1e7, (ch["offset"]+ch["duration"])/1e7, ch["text"]))
    toks = text.split()
    if len(toks) == len(words): words = [(a, b, t) for (a, b, _), t in zip(words, toks)]
    return words

def chunk_words(words, maxw, t0, total_end):
    """agrupa palavras em legendas curtas; devolve [(ini, fim, texto)]"""
    out, cur = [], []
    for w in words:
        cur.append(w)
        if len(cur) >= maxw or re.search(r"[.!?;:]$", w[2]) or (len(cur) >= 2 and w[2].endswith(",")):
            out.append(cur); cur = []
    if cur: out.append(cur)
    res = []
    for i, c in enumerate(out):
        s = c[0][0]; e = out[i+1][0][0] if i+1 < len(out) else c[-1][1] + 0.3
        e = min(e, c[-1][1] + 0.6)
        res.append((t0+s, t0+e, " ".join(x[2] for x in c)))
    return res

def ts_srt(t):
    h, r = divmod(t, 3600); m, s = divmod(r, 60); return f"{int(h):02}:{int(m):02}:{int(s):02},{int((s%1)*1000):03}"
def ts_ass(t):
    h, r = divmod(t, 3600); m, s = divmod(r, 60); return f"{int(h)}:{int(m):02}:{s:05.2f}"

# ---------- desenho ----------
def ease(p): return 1 - (1 - min(max(p, 0), 1)) ** 3

class Canvas:
    def __init__(self, W, H):
        self.W, self.H = W, H; self.s = min(W, H) / 1080
        self.vertical = H > W
        self.fig = plt.figure(figsize=(W/100, H/100), dpi=100, facecolor=BG)
    def title(self, t):
        y = 0.93 if not self.vertical else 0.94
        self.fig.text(0.06, y, t.upper(), color=GREEN, fontsize=22*self.s, fontweight="bold", va="center")
        self.fig.add_artist(plt.Line2D([0.06, 0.16], [y-0.03, y-0.03], color=GREEN, lw=3*self.s))
    def axes(self, narrow=False):
        r = [0.12, 0.40, 0.80, 0.40] if self.vertical else [0.08, 0.20, 0.86, 0.60]
        if narrow: r[2] = 0.58 if self.vertical else 0.72
        ax = self.fig.add_axes(r, facecolor=BG)
        for sp in ("top", "right"): ax.spines[sp].set_visible(False)
        for sp in ("left", "bottom"): ax.spines[sp].set_color("#30363D")
        ax.tick_params(colors=GRAY, labelsize=16*self.s)
        ax.grid(axis="y", color="#1E242C", lw=1); ax.set_axisbelow(True); return ax
    def frame(self):
        self.fig.canvas.draw(); a = np.asarray(self.fig.canvas.buffer_rgba())
        return np.ascontiguousarray(a[..., :3]).tobytes()
    def close(self): plt.close(self.fig)

def draw_bignum(c, p, d):
    c.title(d["title"]); q = ease(p); v = d["from"] + (d["to"]-d["from"]) * q
    c.fig.text(0.5, 0.58, brl(v), color=d.get("color", GREEN), fontsize=(120 if not c.vertical else 112)*c.s, fontweight="black", ha="center", va="center")
    c.fig.text(0.5, 0.42, d["sub"], color=FG, fontsize=30*c.s, ha="center", va="center", alpha=min(1, q*2))
    if "sub2" in d: c.fig.text(0.5, 0.36, d["sub2"], color=GRAY, fontsize=24*c.s, ha="center", va="center", alpha=max(0, q*2-1))

def draw_cards(c, p, d):
    c.title(d["title"]); n = len(d["cards"])
    for i, (lab, val, col) in enumerate(d["cards"]):
        a = ease(p*n - i) if d.get("stagger", True) else 1
        if c.vertical: x0, y0, w, h = 0.08, 0.66-0.17*i, 0.84, 0.14
        else: x0, y0, w, h = 0.06+0.31*i, 0.34, 0.28, 0.34
        c.fig.add_artist(plt.Rectangle((x0, y0), w, h, transform=c.fig.transFigure, fc="#161B22", ec=col, lw=3*c.s, alpha=a))
        c.fig.text(x0+w/2, y0+h*0.72, lab, color=GRAY, fontsize=22*c.s, ha="center", va="center", alpha=a, fontweight="bold")
        c.fig.text(x0+w/2, y0+h*0.35, val, color=col, fontsize=(54 if not c.vertical else 52)*c.s, ha="center", va="center", alpha=a, fontweight="black")

def draw_lines(c, p, d):
    c.title(d["title"]); ax = c.axes(narrow=True); x = np.arange(len(d["x"])); n = max(2, int(len(x)*ease(p)))
    ymin = min(min(s[1]) for s in d["series"]); ymax = max(max(s[1]) for s in d["series"])
    ax.set_xlim(0, len(x)-1); ax.set_ylim(ymin*0.97, ymax*1.05)
    for name, y, col, ls in d["series"]:
        ax.plot(x[:n], y[:n], color=col, lw=5*c.s, ls=ls, solid_capstyle="round")
    if n >= len(x):
        gap = (ymax-ymin)*0.12; pos = []
        for name, y, col, ls in sorted(d["series"], key=lambda t: t[1][-1]):
            yy = y[-1] if not pos else max(y[-1], pos[-1]+gap); pos.append(yy)
            ax.text(len(x)-1+1.5, yy, f"{name}\n{brl(y[-1])}", color=col, fontsize=19*c.s, fontweight="bold", va="center", clip_on=False)
    tick = list(range(0, len(x), 12)); ax.set_xticks(tick); ax.set_xticklabels([d["x"][i] for i in tick])
    ax.yaxis.set_major_formatter(lambda v, _: brl(v))

def draw_bars(c, p, d):
    c.title(d["title"]); ax = c.axes(); q = ease(p)
    names = [b[0] for b in d["bars"]]; vals = np.array([b[1] for b in d["bars"]]); cols = [b[2] for b in d["bars"]]
    b = ax.bar(names, (vals - d["base"]) * q + d["base"], color=cols, width=0.55)
    ax.set_ylim(d["base"], vals.max()*1.12); ax.yaxis.set_major_formatter(lambda v, _: brl(v))
    ax.tick_params(axis="x", labelsize=20*c.s, labelcolor=FG)
    for r, v, col in zip(b, vals, cols):
        if q > .98: ax.text(r.get_x()+r.get_width()/2, v+(vals.max()-d["base"])*0.015, brl(v), color=col, ha="center", fontsize=26*c.s, fontweight="black")

def draw_steps(c, p, d):
    c.title(d["title"]); ax = c.axes(narrow=c.vertical); y = d["y"]; x = np.arange(len(y)); n = max(2, int(len(x)*ease(p)))
    ax.step(x[:n], y[:n], where="post", color=GREEN, lw=5*c.s)
    ax.set_xlim(0, len(x)-1); ax.set_ylim(0, 17)
    tick = list(range(0, len(x), 12)); ax.set_xticks(tick); ax.set_xticklabels([d["x"][i] for i in tick])
    ax.yaxis.set_major_formatter(lambda v, _: f"{v:.0f}%")
    for i, txt, col in d["notes"]:
        if n > i: ax.annotate(txt, (i, y[i]), xytext=(0, 26), textcoords="offset points", color=col, fontsize=22*c.s, fontweight="black", ha="center", arrowprops=dict(arrowstyle="-", color=col))

def draw_list(c, p, d):
    c.title(d["title"]); items = d["items"]; n = len(items)
    for i, (head, body) in enumerate(items):
        a = ease(p*n - i)
        y = 0.74 - i*(0.17 if not c.vertical else 0.17)
        c.fig.text(0.08, y, str(i+1), color=AMBER, fontsize=64*c.s, fontweight="black", va="center", alpha=a)
        c.fig.text(0.16, y+0.025, head, color=FG, fontsize=34*c.s, fontweight="bold", va="center", alpha=a)
        c.fig.text(0.16, y-0.03, body, color=GRAY, fontsize=22*c.s, va="center", alpha=a)

def draw_text(c, p, d):
    c.title(d.get("title", ""))
    q = ease(p)
    c.fig.text(0.5, 0.58, d["big"], color=d.get("color", FG), fontsize=(64 if not c.vertical else 60)*c.s, fontweight="black", ha="center", va="center", alpha=q, linespacing=1.25)
    if "sub" in d: c.fig.text(0.5, 0.40, d["sub"], color=GRAY, fontsize=26*c.s, ha="center", va="center", alpha=q)

def draw_group(c, p, d):
    c.title(d["title"]); ax = c.axes(); q = ease(p); yrs = d["years"]; n = len(yrs); wd = 0.26
    cols = [(AMBER, "Poupança"), (GREEN, "CDI"), (RED, "Inflação")]
    for j, (col, nm) in enumerate(cols):
        vals = [d["ann"][y][j]*q for y in yrs]; xs = np.arange(n) + (j-1)*wd
        b = ax.bar(xs, vals, wd*0.92, color=col, label=nm)
        if q > .98:
            for xx, v in zip(xs, vals): ax.text(xx, v+0.2, f"{v:.1f}".replace(".", ","), color=col, ha="center", fontsize=12.5*c.s, fontweight="bold")
    ax.set_xticks(np.arange(n)); ax.set_xticklabels([y if y != yrs[-1] else y+"*" for y in yrs]); ax.tick_params(axis="x", labelsize=20*c.s, labelcolor=FG)
    ax.set_ylim(0, 17); ax.yaxis.set_major_formatter(lambda v, _: f"{v:.0f}%")
    ax.legend(frameon=False, labelcolor=FG, fontsize=18*c.s, loc="upper left", ncol=3)
    c.fig.text(0.94, 0.135, "* 2026: até nov", color=GRAY, fontsize=14*c.s, ha="right")

DRAW = dict(group=draw_group, bignum=draw_bignum, cards=draw_cards, lines=draw_lines, bars=draw_bars, steps=draw_steps, list=draw_list, text=draw_text)

def render_scene(sc, W, H, seconds, anim_s, fps, out):
    """anima os primeiros anim_s segundos e congela o último quadro até 'seconds'."""
    n = max(2, int(anim_s*fps)); d = sc["draw"]
    pr = subprocess.Popen(["ffmpeg","-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{H}","-r",str(fps),"-i","-",
        "-vf", f"tpad=stop_mode=clone:stop_duration={max(0,seconds-anim_s):.3f},format=yuv420p","-t",f"{seconds:.3f}","-c:v","libx264","-preset","veryfast","-crf","18",str(out)], stdin=subprocess.PIPE)
    for i in range(n):
        cv = Canvas(W, H); DRAW[d["kind"]](cv, i/(n-1), d); pr.stdin.write(cv.frame()); cv.close()
    pr.stdin.close(); pr.wait()

# ---------- trilha ----------
def make_music(seconds, out):
    f = ["-f","lavfi","-i"]
    ex = ",".join(["lowpass=f=900","tremolo=f=0.15:d=0.4",f"afade=t=in:d=4,afade=t=out:st={seconds-5:.1f}:d=5","volume=0.5"])
    mix = "[0][1][2][3]amix=inputs=4:normalize=0," + ex
    sh(["ffmpeg","-y","-loglevel","error", *f, f"sine=f=110:d={seconds:.1f}", *f, f"sine=f=164.8:d={seconds:.1f}", *f, f"sine=f=220.5:d={seconds:.1f}", *f, f"sine=f=277.2:d={seconds:.1f}","-filter_complex",mix,"-ac","2",str(out)])

# ---------- pipeline ----------
def build(ep, fmt):
    mod = importlib.import_module(f"episodes.{ep}")
    cfg = mod.FORMATS[fmt]; scenes = cfg["scenes"]; W, H = cfg["size"]; fps = 15
    outdir = ROOT/"videos"/ep/fmt; wd = outdir/"_work"; shutil.rmtree(wd, ignore_errors=True); wd.mkdir(parents=True)
    voice, rate, pitch = cfg.get("voice", "pt-BR-AntonioNeural"), cfg.get("rate", "+0%"), cfg.get("pitch", "+0Hz")
    t0, caps, wavs, starts, vids = 0.0, [], [], [], []
    for i, sc in enumerate(scenes):
        mp3 = wd/f"s{i:02}.mp3"; words = asyncio.run(tts(sc["say"], mp3, voice, rate, pitch))
        wav = wd/f"s{i:02}.wav"; gap = sc.get("gap", 0.45)
        sh(["ffmpeg","-y","-loglevel","error","-i",str(mp3),"-ar","44100","-ac","1","-af",f"apad=pad_dur={gap}",str(wav)])
        d = dur(wav); wavs.append(wav); starts.append(t0)
        caps += chunk_words(words, cfg.get("capwords", 4), t0, t0+d)
        render_scene(sc, W, H, d, min(sc.get("anim", 4.0), d), fps, wd/f"v{i:02}.mp4"); vids.append(wd/f"v{i:02}.mp4")
        print(f"cena {i+1}/{len(scenes)} {d:.1f}s", flush=True); t0 += d
    (wd/"a.txt").write_text("".join(f"file '{w}'\n" for w in wavs)); (wd/"v.txt").write_text("".join(f"file '{v}'\n" for v in vids))
    sh(["ffmpeg","-y","-loglevel","error","-f","concat","-safe","0","-i",str(wd/"a.txt"),"-af","loudnorm=I=-16:TP=-1.5:LRA=11",str(wd/"voz.wav")])
    sh(["ffmpeg","-y","-loglevel","error","-f","concat","-safe","0","-i",str(wd/"v.txt"),"-c","copy",str(wd/"video.mp4")])
    make_music(t0+1, wd/"music.wav")
    sh(["ffmpeg","-y","-loglevel","error","-i",str(wd/"voz.wav"),"-i",str(wd/"music.wav"),"-filter_complex","[1]volume=0.10[m];[0][m]amix=inputs=2:duration=first:normalize=0","-ar","44100",str(wd/"audio.wav")])
    # legendas SRT + ASS
    with open(outdir/"legenda.srt","w",encoding="utf8") as f:
        for i,(a,b,t) in enumerate(caps,1): f.write(f"{i}\n{ts_srt(a)} --> {ts_srt(b)}\n{t}\n\n")
    fs, mv = (64, 520) if H > W else (56, 70)
    ass = f"""[Script Info]
ScriptType: v4.00+
PlayResX: {W}
PlayResY: {H}
[V4+ Styles]
Format: Name,Fontname,Fontsize,PrimaryColour,OutlineColour,BackColour,Bold,Italic,Underline,StrikeOut,ScaleX,ScaleY,Spacing,Angle,BorderStyle,Outline,Shadow,Alignment,MarginL,MarginR,MarginV,Encoding
Style: D,Inter,{fs},&H00FFFFFF,&H00160E0E,&H80000000,1,0,0,0,100,100,0,0,1,4,1,2,60,60,{mv},1
[Events]
Format: Layer,Start,End,Style,Name,MarginL,MarginR,MarginV,Effect,Text
"""
    for a,b,t in caps: ass += f"Dialogue: 0,{ts_ass(a)},{ts_ass(b)},D,,0,0,0,,{t.upper() if cfg.get('upper') else t}\n"
    (wd/"leg.ass").write_text(ass, encoding="utf8")
    final = outdir/f"{ep}_{fmt}.mp4"
    sh(["ffmpeg","-y","-loglevel","error","-i",str(wd/"video.mp4"),"-i",str(wd/"audio.wav"),"-vf",f"ass={wd/'leg.ass'}:fontsdir=/usr/share/fonts/opentype/inter",
        "-c:v","libx264","-preset","medium","-crf","20","-pix_fmt","yuv420p","-c:a","aac","-b:a","192k","-movflags","+faststart","-shortest",str(final)])
    chapters = [(s, sc.get("chapter")) for s, sc in zip(starts, scenes) if sc.get("chapter")]
    json.dump({"duration": t0, "chapters": chapters}, open(outdir/"info.json","w"), ensure_ascii=False)
    print(f"PRONTO: {final} ({t0:.1f}s)")

if __name__ == "__main__":
    ep = sys.argv[1]
    for fmt in (sys.argv[2:] or ["long"]): build(ep, fmt)
