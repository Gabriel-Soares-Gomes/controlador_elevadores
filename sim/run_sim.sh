#!/usr/bin/env bash
set -e

STD="--std=08"
WORKDIR="sim/work"
LOGDIR="sim/logs"

mkdir -p "$WORKDIR" "$LOGDIR" "sim/imagens_de_forma_de_onda"

echo "=== Compilando pacote e modulos (src/) ==="
ghdl -a $STD --workdir="$WORKDIR" src/elevator_pkg.vhd
ghdl -a $STD --workdir="$WORKDIR" src/elevator_datapath.vhd
ghdl -a $STD --workdir="$WORKDIR" src/elevator_control_unit.vhd
ghdl -a $STD --workdir="$WORKDIR" src/elevator_controller.vhd
ghdl -a $STD --workdir="$WORKDIR" src/global_scheduler_datapath.vhd
ghdl -a $STD --workdir="$WORKDIR" src/global_scheduler_control.vhd
ghdl -a $STD --workdir="$WORKDIR" src/global_scheduler.vhd
ghdl -a $STD --workdir="$WORKDIR" src/building_controller.vhd

echo "=== Concluido com sucesso ==="
