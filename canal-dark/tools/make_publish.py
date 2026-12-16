#!/usr/bin/env python3
"""Gera videos/<ep>/publicacao/PUBLICAR.md com capítulos reais (de info.json), títulos, descrição, tags e horários."""
import json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent; ep = sys.argv[1]
info = json.load(open(ROOT/"videos"/ep/"long"/"info.json"))
def mmss(t): return f"{int(t//60)}:{int(t%60):02d}"
chap = "\n".join(f"{mmss(t)} {n}" for t, n in info["chapters"])
dur = mmss(info["duration"])
SRC = """Fontes (Banco Central do Brasil, Sistema Gerenciador de Séries Temporais - SGS):
- Poupança, rendimento mensal: série 195
- CDI acumulado no mês: série 4391
- IPCA (variação mensal): série 433
- Meta Selic: série 432
https://www3.bcb.gov.br/sgspub"""
METODO = """Metodologia: R$ 1.000 em jan/2020 capitalizados mês a mês até nov/2026 (83 meses). Valores nominais. "CDI bruto" é referência, antes de imposto, taxas e limites de cada produto; o rendimento real de um investimento depende do percentual do CDI que ele paga. Imposto de renda de 15% aplicado sobre o lucro (prazo acima de 720 dias). Rentabilidade passada não garante rentabilidade futura."""
AVISO = "Conteúdo educativo. Não é recomendação de investimento."
md = f"""# PUBLICAR — {ep.upper()} (vídeo longo, {dur})

## Arquivos
- Vídeo: `videos/{ep}/long/{ep}_long.mp4`
- Legenda (SRT, enviar em Legendas > Português): `videos/{ep}/long/legenda.srt`
- Thumbnail: `thumb_A.png` (principal) e `thumb_B.png` (teste A/B no YouTube Studio)

## Título (use A; B e C como teste)
- **A:** Fiz a conta: R$ 1.000 na poupança desde 2020 viraram isto
- B: A poupança perdeu da inflação em 57 de 83 meses (dados do Banco Central)
- C: Sua poupança está perdendo dinheiro? A conta de 2020 até hoje

## Descrição (copiar e colar)
```
R$ 1.000 na poupança desde janeiro de 2020 viraram R$ 1.532. Parece bom? Eu fiz a conta com os dados do Banco Central e comparei com a inflação e com o CDI.

No vídeo:
{chap}

{SRC}

{METODO}

👇 Conta nos comentários: onde está a sua reserva hoje?
Próximo vídeo: quanto R$ 1.000 viram no rotativo do cartão.

{AVISO}

#poupança #educaçãofinanceira #selic
```

## Tags
poupança, poupança ou cdi, poupança rende menos que inflação, cdi, selic, ipca, inflação, educação financeira, reserva de emergência, tesouro selic, renda fixa, onde investir dinheiro parado, rendimento da poupança 2026

## Configurações no YouTube Studio
- Categoria: Educação (ou Finanças pessoais, se disponível) · Idioma: Português (Brasil)
- Público: **Não é conteúdo para crianças**
- Conteúdo alterado/sintético: a narração usa voz sintética. Responda o formulário do Studio de acordo com as orientações atuais do YouTube e, em caso de dúvida, marque que sim. Se você gravar a própria voz, a resposta muda.
- Monetização: ligar anúncios. Vídeos com menos de 8 min não têm anúncios no meio; foco em episódios de 8+ min quando o canal crescer.
- Tela final (últimos 20 s): próximo vídeo + inscrição. Cards: no capítulo "O terceiro número".
- Playlist: "Dinheiro explicado"

## Comentário fixado
> Onde está a sua reserva hoje: poupança, Tesouro, CDB ou outra coisa? Responde com a letra: A) Poupança B) Tesouro C) CDB D) Não sei. Eu respondo os primeiros. 👇
> Todos os números e a metodologia estão na descrição. Corrija-me se encontrar algum erro.

## Primeiras 2 horas (decisivas)
1. Poste o link no Stories/WhatsApp/grupos próprios (sem pedir "like" de forma forçada).
2. Responda todos os comentários em até 10 min.
3. Se o CTR ficar abaixo de 4% após ~1.000 impressões, troque para a thumb B.

## Horários (America/Sao_Paulo, UTC-3)
Estes horários são pontos de partida comuns para finanças em português, não garantia. Calibre em YouTube Studio > Analytics > Público > "Quando seus espectadores estão no YouTube" depois de ~2 semanas.
| Quando | O quê |
|---|---|
| **Qui 17/12, 07:30** | Short 1 (poupança x inflação) — público a caminho do trabalho |
| **Qui 17/12, 12:00** | **Vídeo longo** — horário de almoço (agende no upload pela manhã: Visibilidade > Agendar) |
| **Qui 17/12, 19:30** | Short 2 (Selic) |
| Sex 18/12, 07:30 | (reserva) Short extra, corte do longo |
Rotina semanal sugerida: longos terça e sexta às 12:00; Shorts diários às 07:30, 12:30 e 19:30 nas primeiras 2 semanas, depois reduza para o que performar melhor.
"""
(ROOT/"videos"/ep/"publicacao"/"PUBLICAR.md").write_text(md, encoding="utf8"); print("ok")
