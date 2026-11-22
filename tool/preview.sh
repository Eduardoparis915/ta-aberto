#!/bin/bash
# Abre o app num quadro de iPhone 14, numa janela à direita da tela.
#
#   ./tool/preview.sh          serve o build que já existe
#   ./tool/preview.sh --build  recompila antes
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/development/flutter/bin:$PATH"
PORTA=842

if [ "$1" = "--build" ]; then
  echo "compilando..."
  flutter build web --release 2>&1 | tr '\r' '\n' | tail -1
fi

[ -d build/web ] || { echo "sem build/web — rode com --build"; exit 1; }
cp tool/preview.html build/web/preview.html

# Derruba um servidor anterior na mesma porta antes de subir outro.
lsof -ti tcp:$PORTA 2>/dev/null | xargs kill 2>/dev/null || true
sleep 1
# nohup + disown: sem isso o servidor fica preso como processo filho e
# quem chamou o script nunca recebe o fim dele.
(cd build/web && nohup python3 -m http.server $PORTA >/dev/null 2>&1 & disown) 2>/dev/null
sleep 2
curl -sf -o /dev/null "http://localhost:$PORTA/preview.html" || { echo "servidor não subiu"; exit 1; }

URL="http://localhost:$PORTA/preview.html"
osascript <<APPLESCRIPT
tell application "Finder" to set telaBounds to bounds of window of desktop
set larguraTela to item 3 of telaBounds
set alturaTela to item 4 of telaBounds
set meio to larguraTela / 2

tell application "Google Chrome"
  activate
  set novaJanela to make new window
  set URL of active tab of novaJanela to "$URL"
  -- metade direita da tela, abaixo da barra de menu
  set bounds of novaJanela to {meio, 25, larguraTela, alturaTela}
end tell
APPLESCRIPT
echo "preview em $URL (metade direita da tela)"
