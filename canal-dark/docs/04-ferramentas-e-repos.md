# Ferramentas e repositórios pesquisados

| Projeto | Para quê | Veredito |
|---|---|---|
| [harry0703/MoneyPrinterTurbo](https://github.com/harry0703/MoneyPrinterTurbo) | Gera vídeo curto a partir de um tema: roteiro, stock footage, legenda, TTS (WebUI/API/Docker) | Bom para **Shorts** e prototipagem. Em escala, o resultado é genérico: **risco de desmonetização**. Use como rascunho e edite. |
| [FujiwaraChoki/MoneyPrinter](https://github.com/FujiwaraChoki/MoneyPrinter) | Gera Shorts a partir de um tema (MoviePy), com upload opcional | Mais simples. Upload automático exige OAuth do Google. Mesmo aviso de risco. |
| edge-tts (`pip install edge-tts`) | TTS gratuito com vozes pt-BR (Francisca, Antonio, Thalita) | Boa qualidade inicial. Declare uso de voz sintética. |
| ffmpeg | Montagem, legendas, áudio | Usado em `tools/build_video.py`. |
| Whisper / faster-whisper | Gerar legendas (SRT) a partir do áudio | Recomendado. |
| DaVinci Resolve / CapCut | Edição manual | Recomendado para qualidade e diferenciação. |
| matplotlib / Flourish / Datawrapper | Gráficos de dados animados | Núcleo do diferencial visual. |
| YouTube Data API / Analytics | Métricas e upload | Revisão semanal. |
| Dados: [BCB SGS](https://dadosabertos.bcb.gov.br), IBGE SIDRA, Tesouro Transparente | Fontes primárias gratuitas | Base de todos os roteiros. |

Observação: os dois repositórios "MoneyPrinter" foram encontrados em pesquisa web; não os instalei nem auditei o código. Revise antes de rodar e use chaves de API próprias.

## Skills / conectores disponíveis nesta sessão que ajudam
- `anthropic-skills:deep-research` — pesquisa multifonte para roteiros.
- `anthropic-skills:pptx` / `docs` — roteiros e planos.
- `dataviz` — gráficos consistentes para os vídeos.
- `claude-api` — se quiser automatizar o rascunho de roteiros.
