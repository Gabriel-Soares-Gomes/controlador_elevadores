#!/usr/bin/env bash
set -e

STD="--std=08"
WORKDIR="sim/work"
LOGDIR="sim/logs"

mkdir -p "$WORKDIR" "$LOGDIR" "sim/imagens_de_forma_de_onda"

echo "=== Compilando pacote e modulos (src/) ==="
ghdl -a $STD -Wall --workdir="$WORKDIR" src/elevator_pkg.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/elevator_datapath.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/elevator_control_unit.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/elevator_controller.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/global_scheduler_datapath.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/global_scheduler_control.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/global_scheduler.vhd
ghdl -a $STD -Wall --workdir="$WORKDIR" src/building_controller.vhd

echo "=== Compilando e simulando tb_elevator_controller ==="
ghdl -a $STD -Wall --workdir="$WORKDIR" tb/tb_elevator_controller.vhd
ghdl -e $STD --workdir="$WORKDIR" tb_elevator_controller
ghdl -r $STD --workdir="$WORKDIR" tb_elevator_controller \
    --wave="sim/tb_elevator_controller.ghw" 2>&1 | tee "$LOGDIR/tb_elevator_controller.log"

echo "=== Compilando e simulando tb_global_scheduler ==="
ghdl -a $STD -Wall --workdir="$WORKDIR" tb/tb_global_scheduler.vhd
ghdl -e $STD --workdir="$WORKDIR" tb_global_scheduler
ghdl -r $STD --workdir="$WORKDIR" tb_global_scheduler \
    --wave="sim/tb_global_scheduler.ghw" 2>&1 | tee "$LOGDIR/tb_global_scheduler.log"

echo "=== Compilando e simulando tb_building_controller (12 Cenarios) ==="
ghdl -a $STD -Wall --workdir="$WORKDIR" tb/tb_building_controller.vhd
ghdl -e $STD --workdir="$WORKDIR" tb_building_controller
ghdl -r $STD --workdir="$WORKDIR" tb_building_controller \
    --wave="sim/tb_building_controller.ghw" 2>&1 | tee "$LOGDIR/tb_building_controller.log"

echo "=== Concluido com sucesso ==="
