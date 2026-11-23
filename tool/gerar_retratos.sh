#!/bin/bash
# Gera os retratos de tela em test/goldens/.
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/development/flutter/bin:$PATH"
flutter test test/golden_test.dart --update-goldens -r compact 2>&1 \
  | tr '\r' '\n' | grep -E 'All tests passed|Some tests failed' || true
ls -lh test/goldens/ | awk 'NR>1 {print "  " $5, $9}'
