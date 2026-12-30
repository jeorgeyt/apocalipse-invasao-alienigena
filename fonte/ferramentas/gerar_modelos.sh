#!/bin/bash
# Gera todos os modelos do cenario em 4 processos. Uso: gerar_modelos.sh [modelo ...]
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 4.5/blender.exe}"; cd "$(dirname "$0")/../.."
L=("$@"); [ $# -eq 0 ] && mapfile -t L < <(grep -A1 '^@modelo' fonte/blender/cenario.py | grep -oP '^def \K\w+')
T=$(mktemp -d)
for i in 0 1 2 3; do s=(); for ((k=i;k<${#L[@]};k+=4)); do s+=("${L[k]}"); done; [ ${#s[@]} -eq 0 ] && continue
 ( "$B" -b --python-exit-code 1 --python fonte/blender/cenario.py -- "${s[@]}" > $T/$i.log 2>&1; grep -E "Error|line " $T/$i.log ) & done; wait
echo "gerados: $(cat $T/*.log | grep -c '^OK') de ${#L[@]}"
