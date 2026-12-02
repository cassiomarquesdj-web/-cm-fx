# Foco CM no iPhone a partir do Windows (via Sideloadly).
# Uso (PowerShell):
#   irm https://raw.githubusercontent.com/cassiomarquesdj-web/-cm-fx/claude/personal-productivity-agent-pk7sx3/foco_app/instalar_iphone_windows.ps1 | iex
$ErrorActionPreference = 'Stop'
function Passo($t) { Write-Host "`n==> $t" -ForegroundColor Yellow }

Passo '1/4 iTunes (drivers do iPhone)'
$temItunes = (Test-Path "$env:ProgramFiles\iTunes\iTunes.exe") -or (Test-Path "${env:ProgramFiles(x86)}\iTunes\iTunes.exe")
if (-not $temItunes) {
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    winget install --id Apple.iTunes -e --accept-package-agreements --accept-source-agreements --source winget
  } else {
    Start-Process 'https://www.apple.com/itunes/download/win64'
    Read-Host 'Instale o iTunes pelo site que abriu (NAO o da Microsoft Store) e aperte Enter'
  }
} else { Write-Host 'iTunes ja instalado.' }

Passo '2/4 Baixando o Foco CM para iPhone'
$dest = Join-Path ([Environment]::GetFolderPath('Desktop')) 'FocoCM.ipa'
Invoke-WebRequest 'https://github.com/cassiomarquesdj-web/-cm-fx/releases/download/foco-cm-latest/FocoCM.ipa' -OutFile $dest
Write-Host "Salvo em: $dest"

Passo '3/4 Sideloadly'
$side = @("$env:ProgramFiles\Sideloadly\sideloadly.exe", "${env:ProgramFiles(x86)}\Sideloadly\sideloadly.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $side) {
  Start-Process 'https://sideloadly.io/#download'
  Read-Host 'Baixe e instale o Sideloadly para Windows pelo site que abriu, depois aperte Enter'
  $side = @("$env:ProgramFiles\Sideloadly\sideloadly.exe", "${env:ProgramFiles(x86)}\Sideloadly\sideloadly.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if ($side) { Start-Process $side } else { Write-Host 'Abra o Sideloadly pelo Menu Iniciar.' }

Passo '4/4 Instalar no iPhone'
Write-Host @"
1. Conecte o iPhone no cabo, desbloqueie e toque em 'Confiar'.
2. No Sideloadly: arraste o arquivo FocoCM.ipa (esta na Area de Trabalho) para a janela.
3. Em 'Apple account' digite seu Apple ID e clique em Start. Digite a senha (e o codigo 2FA se pedir).
4. No iPhone: Ajustes > Geral > VPN e Gerenciamento de Dispositivos > seu Apple ID > Confiar.
   Se pedir, ative Ajustes > Privacidade e Seguranca > Modo de Desenvolvedor e reinicie.
5. Abra o Foco CM, aceite as notificacoes e toque em Metas e cobrancas > Testar notificacao agora.
Com Apple ID gratis o app vale 7 dias: repita o passo 2-3 do Sideloadly para renovar.
"@ -ForegroundColor Green
