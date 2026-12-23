#!/bin/bash
# Rehace la isla entera: trazado → relieve → suelo → obra → reparto → datos → .res
cd "$(dirname "$0")" && mkdir -p /tmp/costa && python3 plano.py >/dev/null && python3 perfil.py && python3 suelo.py | tail -1 && python3 datos_lim.py && python3 obra.py && python3 reparto.py | tail -1 && python3 datos.py
cd ../.. && ${GODOT:-godot} --headless --path . --script res://pruebas/costa/importar.gd -- datos suelo obra piezas sitios sombras
