#!/bin/bash
# V=nombre OJO="…" ver.sh WxH cols → /tmp/z.jpg
R=${1:-800x700}; C=${2:-2}; rm -rf /tmp/ver; mkdir -p /tmp/ver; cd /home/claude/cardakar
timeout 200 xvfb-run -a -s "-screen 0 ${R}x24" /home/claude/godot/Godot_v4.8-stable_linux.x86_64 --path . --rendering-driver opengl3 --audio-driver Dummy --resolution $R res://pruebas/real/Ver.tscn 2>&1 | grep -i "SCRIPT\|shader\|res://\|at: " | grep -v vsync | head
montage /tmp/ver/*.png -tile ${C}x -geometry +2+2 -quality 90 /tmp/z.jpg
