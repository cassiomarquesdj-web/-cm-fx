#!/usr/bin/env python3
"""Monta um vídeo 1920x1080: áudio + imagens (zoom lento) + legenda SRT queimada.
Uso: build_video.py --audio a.mp3 --images pasta [--srt leg.srt] --out saida.mp4
As imagens são distribuídas igualmente pela duração do áudio, em ordem alfabética.
Requer ffmpeg/ffprobe."""
import argparse, subprocess, sys, tempfile, shutil
from pathlib import Path

def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"Erro:\n{' '.join(cmd)}\n{r.stderr[-1500:]}")
    return r.stdout

def duration(p):
    return float(run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",str(p)]).strip())

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--audio", required=True)
    ap.add_argument("--images", required=True)
    ap.add_argument("--srt")
    ap.add_argument("--out", required=True)
    ap.add_argument("--fps", type=int, default=25)
    a = ap.parse_args()
    if not shutil.which("ffmpeg"): sys.exit("ffmpeg não encontrado")
    imgs = sorted(p for p in Path(a.images).iterdir() if p.suffix.lower() in {".jpg",".jpeg",".png",".webp"})
    if not imgs: sys.exit("Nenhuma imagem na pasta")
    total = duration(a.audio); per = total/len(imgs)
    tmp = Path(tempfile.mkdtemp())
    clips = []
    frames = max(1, round(per*a.fps))
    for i, im in enumerate(imgs):
        c = tmp/f"c{i:03d}.mp4"
        zoom = "min(zoom+0.0006,1.15)"
        vf = (f"scale=2400:-1,crop=2400:1350,zoompan=z='{zoom}':d={frames}:"
              f"x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1920x1080:fps={a.fps},format=yuv420p")
        run(["ffmpeg","-y","-loop","1","-i",str(im),"-vf",vf,"-frames:v",str(frames),"-c:v","libx264","-preset","veryfast",str(c)])
        clips.append(c)
    lst = tmp/"list.txt"; lst.write_text("".join(f"file '{c}'\n" for c in clips))
    cmd = ["ffmpeg","-y","-f","concat","-safe","0","-i",str(lst),"-i",a.audio]
    if a.srt:
        srt = str(Path(a.srt).resolve()).replace("\\","/").replace(":","\\:").replace("'","\\'")
        cmd += ["-vf", f"subtitles='{srt}':force_style='FontSize=22,Outline=2,Alignment=2,MarginV=60'"]
    cmd += ["-c:v","libx264","-preset","veryfast","-c:a","aac","-b:a","192k","-shortest","-movflags","+faststart",a.out]
    run(cmd); shutil.rmtree(tmp, ignore_errors=True)
    print(f"OK: {a.out} ({total:.1f}s, {len(imgs)} imagens)")

if __name__ == "__main__": main()
