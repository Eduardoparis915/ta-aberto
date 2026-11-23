#!/bin/bash
# Gera os retratos de tela, um por invocacao.
#
# Rodar os quatro numa chamada so trava depois do primeiro, nesta maquina.
# Isolados, cada um leva ~2s. Ver CLAUDE.md.
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/development/flutter/bin:$PATH"
for nome in 'lista no celular' 'lista no escuro' 'detalhe' 'lista no desktop' 'site num monitor'; do
  printf '%-22s' "$nome"
  if flutter test test/golden_test.dart --update-goldens --plain-name "$nome" -r compact 2>&1 \
     | tr '\r' '\n' | grep -qE 'All tests passed'; then echo 'ok'; else echo 'FALHOU'; exit 1; fi
done
echo
ls -lh test/goldens/ | awk 'NR>1 {print "  " $5, $9}'
