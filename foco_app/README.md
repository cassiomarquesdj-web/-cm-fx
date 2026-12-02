# Foco CM (app nativo)

App de cobrança pessoal para iPhone, Mac, Windows e Android: as 3 prioridades do
dia, timer de foco, sequência, prazos, dinheiro do mês e **cobranças por
notificação do sistema**, que chegam mesmo com o app fechado e sem internet.

## Cobranças (padrão, ajustáveis em Metas e cobranças)
| Quando | Notificação |
|---|---|
| 07:43 todo dia | Plano do dia com as prioridades abertas |
| 15:17 seg–sex | Checagem: próxima prioridade + primeiro passo, bloco de 25 min agora |
| 21:07 todo dia | Prestação de contas com o placar |
| 22:30 | Insistência, se o dia tiver menos de 2 feitas |
| Domingo 19:23 | Revisão da semana |
| Horário de cada prioridade | "Hora de: …" |
| 3 dias antes, véspera e dia de cada prazo, 09:00 | Aviso de prazo |
| Fim do bloco de foco | Bloco concluído |

## Builds
O workflow `.github/workflows/foco-cm.yml` testa e gera os 4 apps a cada push em
`foco_app/` (aba Actions → execução → Artifacts).

## Instalar no iPhone
O iOS só instala apps assinados. Escolha um caminho:
1. **Pelo MacBook (grátis)**: instale o Xcode, abra `foco_app/ios/Runner.xcworkspace`,
   em Signing & Capabilities escolha seu Apple ID (Personal Team), conecte o iPhone e
   rode `flutter run --release` dentro de `foco_app`. Com conta grátis, reinstale a cada 7 dias.
2. **Sem Mac (grátis)**: baixe `FocoCM-iPhone-ipa` do Actions e instale com
   Sideloadly ou AltStore no Windows, usando seu Apple ID (também renova a cada 7 dias).
3. **Definitivo**: conta Apple Developer (US$ 99/ano) → TestFlight, sem expirar.

## Mac e Windows
- **Mac**: baixe `FocoCM-Mac`, descompacte, arraste para Aplicativos. Na primeira vez:
  botão direito → Abrir (o app não é notarizado).
- **Windows**: baixe `FocoCM-Windows`, descompacte e rode `foco_cm.exe`
  ("Mais informações → Executar assim mesmo" no SmartScreen).
