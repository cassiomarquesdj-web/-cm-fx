# Canal Dark — "Dinheiro Sem Rosto" (nome de trabalho)

Kit completo para lançar e operar um canal dark (sem rosto) de **finanças e economia explicadas**, em português do Brasil.

## Por que este nicho
- Finanças/educação aparecem de forma consistente entre os nichos de maior RPM; Brasil tem demanda grande por educação financeira.
- Funciona sem rosto: narração + infográficos + animação de dados.
- Monetiza por vários caminhos: AdSense, afiliados (corretoras, cartões, cursos, livros), produto digital próprio.
- **Atenção:** o RPM real varia muito. Os números de blogs não têm fonte; meça no seu YouTube Studio.

## Como o kit se organiza
| Pasta | Conteúdo |
|---|---|
| `docs/01-estrategia.md` | Nicho, posicionamento, identidade, calendário e metas |
| `docs/02-monetizacao.md` | Funil de receita e metas por fase |
| `docs/03-compliance.md` | **Leia antes de publicar.** Regras do YouTube sobre IA/conteúdo inautêntico e aviso financeiro |
| `docs/04-ferramentas-e-repos.md` | Repositórios e ferramentas pesquisados, com avaliação |
| `docs/05-ideias-30-videos.md` | 30 pautas com gancho |
| `templates/roteiro.md` | Estrutura de roteiro de 8–10 min |
| `templates/prompts.md` | Prompts para pesquisa, roteiro, título, thumbnail |
| `tools/build_video.py` | Monta vídeo: áudio + imagens (zoom) + legenda queimada, via ffmpeg |
| `videos/ep001/` | Primeiro episódio, pronto como exemplo |

## Fluxo de produção (≈ 4–6 h por vídeo no início)
1. **Pauta** (`05-ideias`) → pesquisa em 3+ fontes primárias (Banco Central, IBGE, Tesouro, B3, CVM).
2. **Roteiro** com `templates/roteiro.md`; use IA só como rascunho e reescreva com sua análise.
3. **Narração**: sua própria voz ou TTS de qualidade (edge-tts, ElevenLabs). Sem avatar de "especialista" falso.
4. **Visuais**: gráficos reais (matplotlib/Flourish), imagens livres, animações.
5. **Montagem**: `python tools/build_video.py ...` ou edite no DaVinci Resolve/CapCut.
6. **Publicação**: título + thumbnail testados, descrição com fontes e aviso.
7. **Análise semanal**: retenção, CTR, RPM; ajuste a pauta.

## Rodar o exemplo
```bash
cd canal-dark
python3 tools/build_video.py --audio videos/ep001/narracao.mp3 (gere com edge-tts ou grave; não versionado) --images videos/ep001/imagens --srt videos/ep001/legenda.srt --out videos/ep001/ep001.mp4
```
Requer `ffmpeg`.
