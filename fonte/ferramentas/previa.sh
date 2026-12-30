#!/bin/bash
# previa.sh saida.jpg colunas modelo[:giro:altura:zoom] ...
S="$1"; C=$2; shift 2; T="$(cygpath -m "$(mktemp -d)")"; "${BLENDER:-/c/Program Files/Blender Foundation/Blender 4.5/blender.exe}" -b --python "$(dirname "$0")/previa.py" -- "$T/p" "$@" 2>&1 | grep -E "Error|line "
[ -n "$FFMPEG_OFF" ] || ffmpeg -v error -y -i "$T/p_%02d.png" -vf "tile=${C}x$((($#+C-1)/C))" -frames:v 1 -q:v 3 "$S"
