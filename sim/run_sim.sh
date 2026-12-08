#!/usr/bin/env bash
set -e

STD="--std=08"
WORKDIR="sim/work"
LOGDIR="sim/logs"

mkdir -p "$WORKDIR" "$LOGDIR" "sim/imagens_de_forma_de_onda"

echo "=== Compilando pacote e modulos (src/) ==="
ghdl -a $STD --workdir="$WORKDIR" src/elevator_pkg.vhd

echo "=== Concluido com sucesso ==="