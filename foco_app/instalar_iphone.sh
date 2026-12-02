#!/bin/bash
# Foco CM: instala tudo no Mac e coloca o app no iPhone conectado.
# Uso (Terminal do Mac):
#   curl -fsSL https://raw.githubusercontent.com/cassiomarquesdj-web/-cm-fx/claude/personal-productivity-agent-pk7sx3/foco_app/instalar_iphone.sh | bash
set -e
BRANCH="claude/personal-productivity-agent-pk7sx3"
REPO="https://github.com/cassiomarquesdj-web/-cm-fx.git"
DIR="$HOME/foco"
passo() { printf "\n\033[1;33m==> %s\033[0m\n" "$1"; }
pare() { printf "\n\033[1;31m%s\033[0m\n" "$1"; exit 1; }
espere() { printf "\n\033[1m%s\033[0m\nAperte Enter quando terminar... " "$1"; read -r _ < /dev/tty; }

[ "$(uname)" = "Darwin" ] || pare "Este script é para o Mac. No Windows, use o Sideloadly com o .ipa."

passo "1/7 Xcode"
if [ ! -d /Applications/Xcode.app ]; then
  open "macappstore://apps.apple.com/app/id497799835" || true
  pare "Instale o Xcode pela App Store (abri a página), abra-o uma vez e rode este comando de novo."
fi
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept || true
xcodebuild -runFirstLaunch || true
if ! xcodebuild -showsdks 2>/dev/null | grep -q iphoneos; then
  echo "Baixando a plataforma iOS do Xcode (pode demorar)..."
  xcodebuild -downloadPlatform iOS || true
fi

passo "2/7 Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" < /dev/tty
fi
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
[ -x /usr/local/bin/brew ] && eval "$(/usr/local/bin/brew shellenv)"

passo "3/7 Flutter e CocoaPods"
command -v flutter >/dev/null 2>&1 || brew install --cask flutter
command -v pod >/dev/null 2>&1 || brew install cocoapods
flutter config --no-analytics >/dev/null 2>&1 || true

passo "4/7 Baixando o Foco CM"
if [ -d "$DIR/.git" ]; then
  git -C "$DIR" fetch -q origin "$BRANCH" && git -C "$DIR" checkout -q "$BRANCH" && git -C "$DIR" reset -q --hard "origin/$BRANCH"
else
  git clone -q -b "$BRANCH" "$REPO" "$DIR"
fi
cd "$DIR/foco_app"
flutter pub get
flutter precache --ios
(cd ios && pod install --repo-update)

passo "5/7 iPhone"
echo "Conecte o iPhone no cabo, desbloqueie e toque em 'Confiar' se aparecer."
for i in $(seq 1 30); do
  ID=$(flutter devices --machine 2>/dev/null | python3 -c "import json,sys
try:
  ds=json.load(sys.stdin)
except Exception: ds=[]
print(next((d['id'] for d in ds if d.get('targetPlatform')=='ios'),''))")
  [ -n "$ID" ] && break
  sleep 3
done
[ -n "$ID" ] || pare "Não achei o iPhone. No iPhone: Ajustes > Privacidade e Segurança > Modo de Desenvolvedor (ative e reinicie). Depois rode de novo."
echo "iPhone encontrado: $ID"

passo "6/7 Assinatura com seu Apple ID (só na primeira vez)"
if ! grep -q "DEVELOPMENT_TEAM" ios/Runner.xcodeproj/project.pbxproj; then
  open ios/Runner.xcworkspace
  espere "No Xcode: clique em 'Runner' (à esquerda) > aba 'Signing & Capabilities' > em 'Team' escolha seu Apple ID
(se não aparecer: Add an Account... e entre com seu Apple ID). Se der erro de 'Bundle Identifier', troque
'com.marqueslab.focoCm' por algo seu, ex.: com.cassio.focoCm. Depois feche o Xcode."
fi

passo "7/7 Instalando no iPhone"
flutter run --release -d "$ID" --no-resident || pare "A instalação falhou. Copie as últimas linhas acima e mande para o Claude."

printf "\n\033[1;32mPronto! O Foco CM está no iPhone.\033[0m\n"
echo "Se o app não abrir: no iPhone, Ajustes > Geral > VPN e Gerenciamento de Dispositivos > seu Apple ID > Confiar."
echo "Depois abra o app, aceite as notificações e toque em Metas e cobranças > Testar notificação agora."
echo "Com Apple ID grátis o app vale 7 dias: para renovar, rode este mesmo comando de novo."
