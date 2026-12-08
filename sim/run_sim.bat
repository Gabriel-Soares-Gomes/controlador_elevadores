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

echo === Concluido com sucesso ===
exit /b 0

:erro
echo ERRO na compilacao ou simulacao!
exit /b 1