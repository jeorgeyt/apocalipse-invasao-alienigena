#!/bin/bash
# godot.sh importar | montar | <argumentos da godot>
G="${GODOT:-$HOME/Downloads/Godot_v4.6-stable_win64.exe/Godot_v4.6-stable_win64_console.exe}"; cd "$(dirname "$0")/../.."
case "$1" in
 importar) "$G" --headless --path . --import ;;
 montar) "$G" --headless --path . res://ferramentas_godot/criar_materiais.tscn && "$G" --headless --path . res://ferramentas_godot/assar_multidao.tscn && "$G" --headless --path . res://ferramentas_godot/montar.tscn ;;
 *) "$G" --path . "$@" ;;
esac
