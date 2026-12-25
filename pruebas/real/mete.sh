#!/bin/bash
# mete.sh v1 v2 … : pasa /tmp/real a Godot (mallas y texturas) e importa
cd "$(dirname "$0")/../.."
for v in "$@"; do for q in c n; do f=texturas/r_${v}_$q.png.import; [ -f $f ] || cat > $f <<X
[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://texturas/r_${v}_$q.png"

[params]

compress/mode=1
compress/high_quality=false
compress/lossy_quality=0.6
compress/normal_map=2
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
X
done; done
G=${GODOT:-/home/claude/godot/Godot_v4.8-stable_linux.x86_64}
timeout 300 $G --headless --path . --script res://pruebas/real/importa.gd -- "$@" 2>&1 | grep -v "^Godot\|^$\|Identifier\|OpenGL" | head -20
timeout 300 $G --headless --path . --import 2>&1 | grep -i "error" | head
