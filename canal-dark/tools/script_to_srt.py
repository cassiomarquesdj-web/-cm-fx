#!/usr/bin/env python3
"""Gera SRT aproximado de um roteiro (uma frase por linha) distribuindo o tempo
pelo número de caracteres. Para precisão, use faster-whisper.
Uso: script_to_srt.py roteiro.txt duracao_segundos saida.srt"""
import sys
def ts(s):
    h,s=divmod(s,3600); m,s=divmod(s,60); return f"{int(h):02}:{int(m):02}:{int(s):02},{int((s%1)*1000):03}"
lines=[l.strip() for l in open(sys.argv[1],encoding="utf8") if l.strip()]
dur=float(sys.argv[2]); tot=sum(len(l) for l in lines); t=0; out=[]
for i,l in enumerate(lines,1):
    d=dur*len(l)/tot; out.append(f"{i}\n{ts(t)} --> {ts(t+d)}\n{l}\n"); t+=d
open(sys.argv[3],"w",encoding="utf8").write("\n".join(out))
