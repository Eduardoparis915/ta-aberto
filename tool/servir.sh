#!/bin/bash
# Compila e serve o app para o quadro de iPhone, com recarga automática.
#
#   ./tool/servir.sh            serve o build que já existe
#   ./tool/servir.sh --build    recompila antes (o quadro recarrega sozinho)
#
# Quando roda dentro do Orca, abre o quadro como aba ao lado do terminal.
# A página fica observando o carimbo de build e se recarrega sozinha, então
# basta rodar isto uma vez por sessão.
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/development/flutter/bin:$PATH"
PORTA=8420

if [ "$1" = "--build" ]; then
  # Sem service worker: ele serviria o build anterior do cache,
  # e o quadro mostraria sempre a versão velha.
  flutter build web --release --pwa-strategy=none 2>&1 | tr '\r' '\n' | tail -1
fi

[ -d build/web ] || { echo "sem build/web — rode com --build"; exit 1; }

# Por padrão o Flutter busca o CanvasKit em gstatic.com. Aqui ele passa a
# usar a cópia local: funciona sem rede e sem depender de um domínio que o
# navegador embutido possa bloquear.
python3 - <<'PATCH'
p = 'build/web/flutter_bootstrap.js'
s = open(p).read()
alvo = '_flutter.loader.load()'
if alvo in s:
    s = s.replace(alvo, '_flutter.loader.load({config:{canvasKitBaseUrl:"canvaskit/",canvasKitVariant:"full"}})')
    open(p, 'w').write(s)
    print('  canvaskit apontado para a cópia local')
PATCH

cp tool/preview.html build/web/preview.html
date +%s > build/web/carimbo.txt      # é o que a página observa

if true; then
  lsof -ti tcp:$PORTA 2>/dev/null | xargs kill 2>/dev/null || true
  sleep 1
  # setsid-like: sem o `< /dev/null` e o redirecionamento completo, quem
# chama o script continua preso ao servidor.
(cd build/web && nohup python3 ../../tool/servidor.py $PORTA </dev/null >/dev/null 2>&1 &) 
  sleep 2
fi
curl -sf -o /dev/null "http://localhost:$PORTA/preview.html" \
  || { echo "servidor não subiu"; exit 1; }
echo "servindo em http://localhost:$PORTA/preview.html"

ORCA=/Applications/Orca.app/Contents/Resources/bin/orca
if [ "$TERM_PROGRAM" = "Orca" ] && [ -x "$ORCA" ]; then
  if ! "$ORCA" tab list --json 2>/dev/null | grep -q "preview.html"; then
    "$ORCA" tab create --url "http://localhost:$PORTA/preview.html" >/dev/null 2>&1 \
      && echo "aba aberta no Orca, ao lado do terminal"
  else
    echo "a aba já está aberta no Orca"
  fi
fi
