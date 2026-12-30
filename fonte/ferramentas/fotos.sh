#!/bin/bash
# fotos.sh folha.jpg colunas foto ...   (ver ferramentas_godot/fotos.gd)
S="$1"; C=$2; shift 2; T="$(cygpath -m "$(mktemp -d)")"
timeout 100 bash "$(dirname "$0")/godot.sh" --resolution 1600x900 res://ferramentas_godot/fotos.tscn -- "$T" "$@" 2>&1 | grep -E "ERROR|at:|foto |gd:" | sort | uniq -c | sort -rn | head -30
k=0; for q in "$@"; do n="${q%%:*}"; [ -f "$T/$n.jpg" ] && cp "$T/$n.jpg" "$T/s_$(printf %02d $k).jpg"; k=$((k+1)); done
ffmpeg -v error -y -i "$T/s_%02d.jpg" -vf "scale=${L:-960}:-1,tile=${C}x$((($#+C-1)/C))" -frames:v 1 -q:v 3 "$S"
