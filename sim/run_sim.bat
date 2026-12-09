@echo off
setlocal
set STD=--std=08
set WORKDIR=sim\work
set LOGDIR=sim\logs

if not exist "%WORKDIR%" mkdir "%WORKDIR%"
if not exist "%LOGDIR%" mkdir "%LOGDIR%"
if not exist "sim\imagens_de_forma_de_onda" mkdir "sim\imagens_de_forma_de_onda"

echo === Compilando pacote e modulos (src/) ===
ghdl -a %STD% --workdir=%WORKDIR% src\elevator_pkg.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\elevator_datapath.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\elevator_control_unit.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\elevator_controller.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\global_scheduler_datapath.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\global_scheduler_control.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\global_scheduler.vhd || goto :erro
ghdl -a %STD% --workdir=%WORKDIR% src\building_controller.vhd || goto :erro

echo === Concluido com sucesso ===
exit /b 0

:erro
echo ERRO na compilacao ou simulacao!
exit /b 1
