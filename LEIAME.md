# Apocalipse - Invasão Alienígena (prólogo)

Godot 4.6 + Blender 4.5. Abra `project.godot` na Godot e aperte F5. Estado do projeto e pendências: `PROGRESSO.txt`.

## Controles
| | Teclado/mouse | Controle | Celular |
|---|---|---|---|
| Andar / olhar | WASD + mouse | analógicos | polegar esquerdo / direito |
| Usar, ler, acariciar | E ou clique | A | botão USAR |
| Correr | Shift | L3 | alavanca até o fim |
| Objetivos / pausa | Tab / Esc | Y / Start | botões do topo |

E durante a abertura pula a cena.

## Onde mexer
- `scripts/textos.gd`: notas, recibos e cartas. `scripts/diretor.gd`: roteiro, legendas e final.
- `scripts/jogo.gd`: `NOME_ESTUDIO` (aparece sob o logo). `scripts/logo_gato.gd`: logo provisório.
- `cenas/prologo.tscn`: a casa e a cidade, editáveis na Godot.
- `fonte/blender/modelos/*.blend`: modelos editáveis. Exporte por cima do `.gltf` de mesmo nome em `assets/modelos`.
- `scripts/corpo.gd`, `monstro.gd`, `gato.gd`: animação feita por código (cinemática inversa).
- `scripts/musculos.gd` (músculos da criatura), `multidao.gd` (multidão do final), `luz_area.gd` (TV e janelas).

## Ferramentas (Git Bash, na raiz)
- `fonte/ferramentas/gerar_modelos.sh [modelo]` recria cenário a partir de `fonte/blender/cenario.py`; personagens em `personagens.py`. **Sobrescreve o `.blend` e o `.gltf` de mesmo nome.**
- Personagens: `blender -b --python fonte/blender/personagens.py -- monstro`. Depois de mudar a criatura ou `monstro.gd`, rode também `-- monstro_multidao`, `importar` e `godot.sh --headless res://ferramentas_godot/assar_multidao.tscn`.
- `fonte/ferramentas/godot.sh importar` e `godot.sh montar`. **`montar` recria `cenas/*.tscn` e apaga edições manuais nelas.**
- `fonte/ferramentas/godot.sh --headless res://ferramentas_godot/teste.tscn` joga o prólogo inteiro e confere tudo.

## Exportação
Presets prontos: Android, Windows e Linux. Troque `com.exemplo.apocalipse` pelo identificador da empresa antes de publicar.
Windows: `fonte/ferramentas/godot.sh --headless --export-release Windows exportado/windows/Apocalipse.exe` (modelos em `fonte/ferramentas/modelos_exportacao`).
Android: `fonte/ferramentas/godot.sh --headless --export-debug Android exportado/apocalipse-prologo.apk`.
Linux ainda precisa do modelo de exportação da 4.6 (está em `D:/AndroidDev/downloads/godot/templates.tpz`). iOS e macOS precisam de um Mac.

MSAA + SSAO gera blocos pretos na RX 580; por isso o PC usa SMAA (`scripts/jogo.gd`).
