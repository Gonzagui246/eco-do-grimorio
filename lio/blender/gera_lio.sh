#!/bin/bash
# Gera o Lio do zero: parte SEMPRE do lio.blend sem a cabeça nova (cópia em backup/2026-12-23_lio_novo), porque lio_rosto.py não pode rodar
# duas vezes em cima do mesmo arquivo. Leva uns 7 minutos. Uso (Git Bash):  bash blender/gera_lio.sh          Prova rápida, só a cabeça e a roupa:
#   bash blender/gera_lio.sh --previa      grava assets/characters/lio/previa.glb, sem mexer no lio.glb
set -e
cd "$(dirname "$0")"
B="/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"
export MSYS_NO_PATHCONV=1
cp ../../backup/2026-12-23_lio_novo/lio.blend lio.blend
"$B" --background --python lio_rosto.py -- "$@" < /dev/null
[ "$1" = "--previa" ] || "$B" --background --python lio.py -- --so-animacao < /dev/null
