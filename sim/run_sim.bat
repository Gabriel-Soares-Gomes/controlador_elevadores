@echo off
setlocal
set STD=--std=08
set WORKDIR=sim\work
set LOGDIR=sim\logs

if not exist "%WORKDIR%" mkdir "%WORKDIR%"
if not exist "%LOGDIR%" mkdir "%LOGDIR%"
if not exist "sim\imagens_de_forma_de_onda" mkdir "sim\imagens_de_forma_de_onda"

echo === Compilando pacote e modulos (src/) ===
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\elevator_pkg.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\elevator_datapath.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\elevator_control_unit.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\elevator_controller.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\global_scheduler_datapath.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\global_scheduler_control.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\global_scheduler.vhd || goto :erro
ghdl -a %STD% -Wall --workdir=%WORKDIR% src\building_controller.vhd || goto :erro

echo === Compilando e simulando tb_elevator_controller ===
ghdl -a %STD% -Wall --workdir=%WORKDIR% tb\tb_elevator_controller.vhd || goto :erro
ghdl -e %STD% --workdir=%WORKDIR% tb_elevator_controller || goto :erro
ghdl -r %STD% --workdir=%WORKDIR% tb_elevator_controller --wave=sim\tb_elevator_controller.ghw > "%LOGDIR%\tb_elevator_controller.log" 2>&1 || goto :erro
type "%LOGDIR%\tb_elevator_controller.log"

echo === Compilando e simulando tb_global_scheduler ===
ghdl -a %STD% -Wall --workdir=%WORKDIR% tb\tb_global_scheduler.vhd || goto :erro
ghdl -e %STD% --workdir=%WORKDIR% tb_global_scheduler || goto :erro
ghdl -r %STD% --workdir=%WORKDIR% tb_global_scheduler --wave=sim\tb_global_scheduler.ghw > "%LOGDIR%\tb_global_scheduler.log" 2>&1 || goto :erro
type "%LOGDIR%\tb_global_scheduler.log"

echo === Compilando e simulando tb_building_controller (12 Cenarios) ===
ghdl -a %STD% -Wall --workdir=%WORKDIR% tb\tb_building_controller.vhd || goto :erro
ghdl -e %STD% --workdir=%WORKDIR% tb_building_controller || goto :erro
ghdl -r %STD% --workdir=%WORKDIR% tb_building_controller --wave=sim\tb_building_controller.ghw > "%LOGDIR%\tb_building_controller.log" 2>&1 || goto :erro
type "%LOGDIR%\tb_building_controller.log"

echo === Concluido com sucesso ===
exit /b 0

:erro
echo ERRO na compilacao ou simulacao!
exit /b 1
