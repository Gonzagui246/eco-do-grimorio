#!/bin/bash
# Finaliza os filmes da abertura no EffectCraft e grava os .ogv que o Godot toca.
# Uso: EFFECTCRAFT=<effectcraft-cli> ./junta.sh titulo|sonho     (os quadros do sonho ficam em quadros/; LIO_SOM = arquivo de som)
set -e
AQUI=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d); E=${EFFECTCRAFT:-effectcraft-cli}
COMP=$(tr '[:lower:]' '[:upper:]' <<< "${1:0:1}")${1:1}
"$E" script "$AQUI/$1.jsx" --empty --save-as "$T/$1.ecproj" > /dev/null
mkdir "$T/q"; "$E" render --project "$T/$1.ecproj" --comp "$COMP" --out "$T/q/q_[####].png" --format png
SOM=(); [ -n "$LIO_SOM" ] && SOM=(-i "$LIO_SOM" -c:a libvorbis -q:a 5 -shortest)
ffmpeg -v error -y -framerate 24 -pattern_type glob -i "$T/q/*.png" "${SOM[@]}" -c:v libtheora -q:v ${QUALIDADE:-7} -g 24 -pix_fmt yuv420p "$AQUI/../assets/filmes/$1.ogv"
ls -la "$AQUI/../assets/filmes/$1.ogv"; rm -r "$T"
